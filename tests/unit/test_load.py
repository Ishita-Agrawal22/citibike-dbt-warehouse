import io
import urllib.request
import zipfile

import pytest

from load import BUCKET, COLUMNS, SchemaDrift, check_columns, month_of, read_month


def zipped(text):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        archive.writestr("rides.csv", text)
    return buffer.getvalue()


def test_expected_columns_pass_in_any_order():
    check_columns(reversed(COLUMNS), "file")


@pytest.mark.parametrize("found", [COLUMNS[1:], COLUMNS + ["new_column"]])
def test_missing_or_new_column_fails(found):
    with pytest.raises(SchemaDrift):
        check_columns(found, "file")


def test_station_ids_stay_text_and_blanks_become_null():
    row = ["R1", "classic_bike", "2024-01-01 00:00:00", "2024-01-01 00:10:00",
           "A", "5190.10", "", "", "40.7", "-74.0", "", "", "member"]
    table = read_month(zipped(",".join(COLUMNS) + "\n" + ",".join(row)), "202401", "file")
    assert table["start_station_id"].to_pylist() == ["5190.10"]
    assert table["end_station_id"].to_pylist() == [None]
    assert table["source_month"].to_pylist() == ["202401"]


@pytest.mark.parametrize("key, month", [
    ("JC-202401-citibike-tripdata.csv.zip", "202401"),
    ("JC-202510-citibike-tripdata.zip", "202510"),
    ("JC-202207-citbike-tripdata.csv.zip", "202207"),
    ("202401-citibike-tripdata.zip", None),
])
def test_month_is_read_from_every_file_name_style(key, month):
    assert month_of(key) == month


def test_real_schema_change_of_february_2021_is_caught():
    # January 2021 was the last month published in the old format.
    key = "JC-202101-citibike-tripdata.csv.zip"
    with urllib.request.urlopen(BUCKET + key) as response:
        with pytest.raises(SchemaDrift, match="rideable_type"):
            read_month(response.read(), "202101", key)
