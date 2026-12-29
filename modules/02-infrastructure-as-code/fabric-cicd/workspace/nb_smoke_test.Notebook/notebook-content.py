# Fabric notebook source

# METADATA ********************

# META {
# META   "kernel_info": {
# META     "name": "synapse_pyspark"
# META   },
# META   "dependencies": {
# META     "lakehouse": {
# META       "default_lakehouse": "00000000-0000-0000-0000-00000000b001",
# META       "default_lakehouse_name": "lh_bronze",
# META       "default_lakehouse_workspace_id": "00000000-0000-0000-0000-00000000f001"
# META     }
# META   }
# META }

# MARKDOWN ********************

# # nb_smoke_test
#
# Proves the deployment worked:
#
# 1. The **default lakehouse** is the bronze lakehouse *in this workspace*. The ids in the
#    metadata above are placeholders; `parameter.yml` swaps them for the real ids at deploy time.
# 2. The **variable library** has the value set for this environment active.
# 3. Writing to another lakehouse by name works without hard-coded ids.

# CELL ********************

# MAGIC %run nb_utils

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

config = get_config()
print(f"Environment: {config['environment']}")

df = spark.range(config["sample_rows"]).withColumnRenamed("id", "row_id")

# Default lakehouse (bronze): a plain table name is enough.
df.write.mode("overwrite").saveAsTable("smoke_test")

# Silver: found by name through the variable library.
df.write.mode("overwrite").format("delta").save(table_path(config["silver_lakehouse"], "smoke_test"))

print(f"Wrote {df.count()} rows to bronze and silver.")

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }
