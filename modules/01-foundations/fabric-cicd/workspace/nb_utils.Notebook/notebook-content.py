# Fabric notebook source

# METADATA ********************

# META {
# META   "kernel_info": {
# META     "name": "synapse_pyspark"
# META   },
# META   "dependencies": {}
# META }

# MARKDOWN ********************

# # nb_utils
#
# Shared helpers. Other notebooks load them with `%run nb_utils`.
#
# Nothing in here knows which workspace or environment it runs in. It asks the variable
# library, and fabric-cicd made sure the right value set is active when it deployed.

# CELL ********************

def get_config() -> dict:
    """The active values of vl_medallion, as a plain dict."""
    vl = notebookutils.variableLibrary.getLibrary("vl_medallion")
    return {
        "environment": vl.environment,
        "bronze_lakehouse": vl.bronze_lakehouse,
        "silver_lakehouse": vl.silver_lakehouse,
        "gold_lakehouse": vl.gold_lakehouse,
        "sample_rows": int(vl.sample_rows),
    }


def table_path(lakehouse_name: str, table: str, schema: str = "dbo") -> str:
    """OneLake path to a table in a lakehouse in this workspace, found by name, not by id."""
    lakehouse = notebookutils.lakehouse.getWithProperties(lakehouse_name)
    return f"{lakehouse['properties']['abfsPath']}/Tables/{schema}/{table}"

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }
