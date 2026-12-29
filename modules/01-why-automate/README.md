# Module 01: Why automation matters

*Part 1, Build the Foundation · 09:00 to 09:20 · Peer and Erwin*

The same small platform, built three ways: a workspace on a capacity, three lakehouses, a role
assignment and a notebook. By hand it's about 50 clicks and 10 minutes. With the Fabric CLI it's
six commands. With the REST API it's an hour of work the first time, and 30 seconds every time
after that.

## Samples

| File | What |
| --- | --- |
| [manual-cli-commands.txt](samples/manual-cli-commands.txt) | The Fabric CLI commands typed one at a time in the interactive shell |
| [automate-sample-cli.sh](samples/automate-sample-cli.sh) | The same commands as a bash script |
| [automate-sample-cli.ps1](samples/automate-sample-cli.ps1) | …as PowerShell |
| [automate-sample-cli.py](samples/automate-sample-cli.py) | …as Python calling the CLI |
| [automate-sample-restapi.py](samples/automate-sample-restapi.py) | The same platform through the Fabric REST API directly |
| [Rebrickable - Ingest.Notebook](samples/Rebrickable%20-%20Ingest.Notebook/) | The notebook the scripts import |

Every script has a config block at the top. Fill in your capacity name and a user or group
object ID, run `fab auth login`, and run the script from the repository root.

## Try it

Run `automate-sample-cli.sh` twice. The second run fails on the first item that already exists.
Keep that in mind for [module 02](../02-infrastructure-as-code/README.md), where every tool is
judged by its second run.
