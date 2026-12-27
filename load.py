"""Download Citi Bike Jersey City trip files and save one Parquet file per month.

Every file is checked against the expected columns before it is saved, so a change
in the source schema stops the load instead of reaching the warehouse.
"""
import io
import re
import urllib.request
import zipfile
from pathlib import Path

import pyarrow as pa
import pyarrow.csv as pacsv
import pyarrow.parquet as pq

BUCKET = "https://s3.amazonaws.com/tripdata/"
FIRST_MONTH = "202102"  # first month in the current source format
OUT = Path(__file__).parent / "data" / "rides"

COLUMNS = [
    "ride_id", "rideable_type", "started_at", "ended_at",
    "start_station_name", "start_station_id", "end_station_name", "end_station_id",
    "start_lat", "start_lng", "end_lat", "end_lng", "member_casual",
]


class SchemaDrift(Exception):
    pass


def check_columns(found, source):
    missing = sorted(set(COLUMNS) - set(found))
    unexpected = sorted(set(found) - set(COLUMNS))
    if missing or unexpected:
        raise SchemaDrift(f"{source}: missing columns {missing}, unexpected columns {unexpected}")


def month_of(key):
    # File names are not consistent: some lack ".csv", one is spelled "citbike".
    match = re.fullmatch(r"JC-(\d{6})-citi?bike-tripdata(\.csv)?\.zip", key)
    return match and match[1]


def source_files():
    with urllib.request.urlopen(BUCKET + "?list-type=2&prefix=JC-") as response:
        keys = re.findall(r"<Key>([^<]+)</Key>", response.read().decode())
    months = {month_of(key): key for key in keys if month_of(key)}
    return {month: key for month, key in sorted(months.items()) if month >= FIRST_MONTH}


def read_month(zip_bytes, month, source):
    """Return the month as a table of text columns; types are cast in the staging model."""
    with zipfile.ZipFile(io.BytesIO(zip_bytes)) as archive:
        name = next(n for n in archive.namelist() if n.endswith(".csv") and "__MACOSX" not in n)
        data = archive.read(name)
    header = pacsv.open_csv(io.BytesIO(data)).schema.names
    check_columns(header, source)
    table = pacsv.read_csv(
        io.BytesIO(data),
        convert_options=pacsv.ConvertOptions(
            column_types={column: pa.string() for column in COLUMNS},
            include_columns=COLUMNS,
            strings_can_be_null=True,
        ),
    )
    return table.append_column("source_month", pa.array([month] * len(table), pa.string()))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for month, key in source_files().items():
        target = OUT / f"{month}.parquet"
        if target.exists():
            continue
        with urllib.request.urlopen(BUCKET + key) as response:
            table = read_month(response.read(), month, key)
        partial = target.with_suffix(".tmp")
        pq.write_table(table, partial)
        partial.rename(target)
        print(f"{month}: {len(table):,} rides")


if __name__ == "__main__":
    main()
