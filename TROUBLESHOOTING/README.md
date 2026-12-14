# Troubleshooting — Symptoms of a SEGW Service

When an OData V2 service answers wrongly, the symptom usually points to a small set of causes.
This chapter maps symptoms to the likely cause, the tool that confirms it and the fix. The
fixes are the rules in [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md);
each row cites the rule instead of repeating it. Registration, aliases, ICF nodes and caches are
set up as described in [`../ADMINISTRATION/README.md`](../ADMINISTRATION/README.md).

| Symptom | Likely cause | Tool | Fix |
|---|---|---|---|
| A modifying request returns HTTP 403 | CSRF token missing or invalid | `/IWFND/GW_CLIENT`, payload trace | Fetch the token, send it with the request — [CSRF 403](#csrf-403) |
| A model change does not appear in `$metadata` or in the UI | Stale metadata cache | `/IWFND/MAINT_SERVICE` | Clean up the cache on hub and backend — [Stale metadata cache](#stale-metadata-cache) |
| `$metadata` itself fails | Error in `DEFINE`, or a model the framework cannot build | Error logs | [`$metadata` errors](#metadata-errors) |
| The service is not found at all | Service not registered, ICF node inactive, or no system alias | `/IWFND/MAINT_SERVICE`, `SICF` | [`../ADMINISTRATION/README.md`](../ADMINISTRATION/README.md) |
| HTTP 500 without a business message | Runtime error in the DPC or a called function module | `ST22`, error logs | [Short dumps](#short-dumps) |
| Deep insert: nested items arrive empty | Component names of the deep type do not match the navigation properties | Payload trace, debugger | GW Rule 3.5 — [Deep insert component mismatch](#deep-insert-component-mismatch) |
| Sort or filter correct on page 1, wrong on later pages | Query options applied in memory after paging | `/IWFND/GW_CLIENT` with `$skip` | GW Rules 4.3, 11.1 — [Page-local sort and filter](#page-local-sort-and-filter) |
| GET on a key that does not exist returns HTTP 200 with an empty entity | No not-found exception | `/IWFND/GW_CLIENT` | GW Rule 4.5 — [404 vs empty 200](#404-vs-empty-200) |
| A business error arrives with an unexpected HTTP status | Business exception raised without `http_status_code` | `/IWFND/GW_CLIENT`, error logs | GW Rule 5.1 — [HTTP status of a business exception](#http-status-of-a-business-exception) |
| The error response shows program, table or class names | Raw exception text, or a system exception as `previous` | `/IWFND/GW_CLIENT`, error logs | GW Rule 5.5 — [Raw text in the error response](#raw-text-in-the-error-response) |
| A failed request still left data behind | Changes written before the failing check | Database, error logs | GW Rule 6.3 — [Missing commit, data kept after an error](#missing-commit-data-kept-after-an-error) |
| A remote change is not saved although the request succeeded | Remote BAPI not committed on its destination | Target system | GW Rule 6.4 — [Missing commit, data kept after an error](#missing-commit-data-kept-after-an-error) |
| A changeset ends in a short dump | `COMMIT WORK` inside a CRUD method, in a changeset with several operations | `ST22` | GW Rule 6.1 |

## Error logs

SAP Gateway keeps an error log on each side
([Error Log](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/0f/f5ff5082d2793ee10000000a423f68/content.htm),
[Which Tools Can Be Used for Troubleshooting?](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/52/07bfb9723a42d7b307de2585956c03/content.htm)):

| Log | System | Transaction |
|---|---|---|
| Hub error log | SAP Gateway hub | `/IWFND/ERROR_LOG` |
| Backend error log | Backend system | `/IWBEP/ERROR_LOG` |

Start with the hub log: it shows the request and the error the consumer received. If the error
came from the backend, the backend log holds the context — the messages the DPC wrote with
`rfc_save_log( )` end up there ([`../DPC_EXT/METHODS/Exception.abap`](../DPC_EXT/METHODS/Exception.abap),
section 1). In an embedded deployment both logs are in the same system.

## Payload trace

Transaction `/IWFND/TRACES` configures the payload trace, which records the data a service
receives and sends and can replay a call, and the performance trace
([Configuring Tracing Tools](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/f7/2ff8e9942c41699c96f20fd3155f8d/content.htm)).
Use it to see the exact body a consumer sent — the usual way to find a payload that does not
match the model.

> 🔐 **A payload trace stores business data.** Request and response bodies can hold personal data.
> Switch the trace on for one user and for as short a time as you need, and delete the entries
> afterwards ([ABAPGuide Rule 8.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#88-log-no-secrets-and-no-personal-data-beyond-what-the-purpose-needs)).
> This is a team rule.

To reproduce a request without the consumer, use the SAP Gateway Client, transaction
`/IWFND/GW_CLIENT`, which acts as an HTTP client against the service
([SAP Gateway Client](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/06/2dfe50645c741ae10000000a423f68/content.htm)).

## Short dumps

A runtime error in the DPC, or in a function module it calls, ends in a short dump. Transaction
`ST22` (ABAP Dump Analysis) shows it with the program, the line and the variables. The consumer
receives a technical error; the fix is in the code, and an expected failure must be raised as a
Gateway exception with a safe message instead (GW Rules 5.1, 5.5).

## Stale metadata cache

The hub and the backend cache the model. After a changed model provider class is imported, the
cache must be cleaned up — on the backend by hand
([Metadata Cache](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/b8/fd2651c294256ee10000000a445394/content.htm)).
Typical signs: a new property is missing from `$metadata`, an annotation has no effect, or the
UI still shows a removed field. The cleanup is described in
[`../ADMINISTRATION/README.md`](../ADMINISTRATION/README.md), section "Clean up the metadata cache".

> 💡 **Rule out the cache first.** Clean up both caches before you debug `DEFINE`; most "my change
> does not show" reports end there.

## `$metadata` errors

If `$metadata` itself fails, the framework could not build the model. Common causes:

- `DEFINE` of `MPC_EXT` raised `/IWBEP/CX_MGW_MED_EXCEPTION`, the exception it declares.
  Annotations belong after the call to `super` (GW Rule 3.2); see
  [`../MPC_EXT/METHODS/Define.abap`](../MPC_EXT/METHODS/Define.abap).
- The generated base class and `MPC_EXT` can be out of step after a change in SEGW (GW Rule
  3.1): regenerate, activate, and clean up the cache.

Check the error logs of hub and backend for the exception.

## CSRF 403

Gateway protects modifying requests with a CSRF token. The consumer fetches it with the header
`X-CSRF-Token: Fetch` on a non-modifying request and sends it with every modifying request; if
the validation fails, the response is HTTP 403
([Cross-Site Request Forgery Protection](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/e6/cae27d5e8d4996add4067280c8714e/content.htm)).
Check that the consumer fetches the token first and sends it unchanged. Do not switch the check
off (GW Rule 7.4). [`../BATCH/README.md`](../BATCH/README.md) shows the header
on a `$batch` request.

## Deep insert component mismatch

In `CREATE_DEEP_ENTITY`, the framework matches a table component of the deep type to a
navigation property by its name. If the names differ, the nested data does not reach the
component. Compare the payload in the trace with the deep type in
[`../MPC_EXT/TYPES/Types.abap`](../MPC_EXT/TYPES/Types.abap). GW Rule 3.5 states the naming and
carries a **[verify]** on the matching itself.

## Page-local sort and filter

If `$orderby` or `$filter` is applied in ABAP after the framework or a helper has already cut the
page, every page is sorted or filtered on its own. Page 1 looks right; later pages do not. Test
with `$skip` and compare with a database query. The order is filter, count, sort, page (GW Rule
4.3), and large sets are sorted and filtered in the database read (GW Rule 11.1);
[`../DPC_EXT/METHODS/RuntimeGetEntitySet.abap`](../DPC_EXT/METHODS/RuntimeGetEntitySet.abap)
shows the page-local trap.

## 404 vs empty 200

A GET on a single entity whose key does not exist must fail with HTTP 404 and a message, not
succeed with an empty entity (GW Rule 4.5). If the consumer shows an empty form instead of an
error, check the not-found branch of `GET_ENTITY`;
[`../DPC_EXT/METHODS/GetEntity.abap`](../DPC_EXT/METHODS/GetEntity.abap) shows it.

## HTTP status of a business exception

A business exception raised without `http_status_code` has no status of its own; which status the
consumer finally receives is decided later and is marked **[verify]** in GW Rule 5.1. If a
validation error arrives with an unexpected status, look for a `RAISE` of
`/IWBEP/CX_MGW_BUSI_EXCEPTION` without the parameter and pass one from `gcs_http_status_codes`.

## Raw text in the error response

The error details of a response list every exception of the chain. If they show program, table
or class names, a raw `get_text( )` went into the message container or a system exception was
passed as `previous`. Log the text, raise with a safe message from `zsm_msg` (GW Rule 5.5);
[`../DPC_EXT/METHODS/Exception.abap`](../DPC_EXT/METHODS/Exception.abap), section 4, shows the
pattern.

## Missing commit, data kept after an error

The framework commits a standalone request itself, and the database is committed before the
response is sent even when the request ends with an exception (GW Rule 6.3). Two symptoms follow:

- **Data kept after an error.** A change written directly to the database before a later check
  failed stays. Run every check before the first change, or write through the update task (GW
  Rule 6.3).
- **Remote change missing.** A BAPI called with a destination runs in its own LUW on the target
  system and needs `BAPI_TRANSACTION_COMMIT` on that destination, in a standalone request only
  (GW Rule 6.4); [`../DPC_EXT/METHODS/UpdateEntity.abap`](../DPC_EXT/METHODS/UpdateEntity.abap),
  Example 2, shows it.

A `COMMIT WORK` in a CRUD method is never the fix: in a changeset with several operations it
ends in a short dump (GW Rule 6.1).

## Related

- [`../ADMINISTRATION/README.md`](../ADMINISTRATION/README.md) — registration, system alias, ICF
  node, cache cleanup
- [`../DPC_EXT/METHODS/Exception.abap`](../DPC_EXT/METHODS/Exception.abap) — business vs
  technical exceptions and the message container
- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — the rules each
  fix cites
- [`../BATCH/README.md`](../BATCH/README.md) — changesets and the CSRF header in `$batch`
- [`../README.md#transaction-handling-sap-luw`](../README.md#transaction-handling-sap-luw) —
  transaction handling in a Gateway service
