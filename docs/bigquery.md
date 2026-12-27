# Running on BigQuery

The models avoid DuckDB-only SQL so they can also run on BigQuery. **This target has not been run yet**; the results in the README come from DuckDB.

The [BigQuery sandbox](https://docs.cloud.google.com/bigquery/docs/sandbox) is free and needs no credit card. Its limits shaped two choices:

- It does not allow DML such as `MERGE`, which dbt snapshots and incremental models depend on. Every model here is a view or a full table build.
- Tables expire after 60 days, and there is a 10 GiB lifetime storage limit that deleting data does not give back. Avoid repeated full rebuilds.

## Steps

1. Open the [BigQuery console](https://console.cloud.google.com/bigquery), sign in, and create a project without adding billing.
2. Install the [Google Cloud CLI](https://cloud.google.com/sdk/docs/install), then sign in and select the project:

   ```bash
   gcloud auth login
   gcloud auth application-default login
   export GCP_PROJECT=your-project-id
   gcloud config set project "$GCP_PROJECT"
   ```

3. Load the monthly files into `raw.rides`:

   ```bash
   python load.py
   bq --location=US mk --dataset raw
   for file in data/rides/*.parquet; do
     bq load --source_format=PARQUET raw.rides "$file"
   done
   ```

4. Build and test:

   ```bash
   pip install dbt-bigquery==1.12.5
   dbt build --target bigquery
   ```

Run the load loop once only. Loading a file again adds its rows again; the staging model removes the repeats, but the storage is still used.
