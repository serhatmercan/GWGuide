# `$batch` — OData V2 Batch Requests (SAP Gateway)

`$batch` lets a client send several OData operations in **one** HTTP request. SAP Gateway
serves it at the service root:

```
POST /sap/opu/odata/sap/ZSM_SRV/$batch
```

Fiori/UI5 clients use it constantly — `sap.ui.model.odata.v2.ODataModel` batches reads and
changes automatically unless batching is explicitly disabled.

## Why it matters

- **Fewer round trips.** A list view plus three value-help reads becomes one request.
- **Atomic changes.** Modifying operations grouped in a *changeset* are meant to be
  committed or rejected together — see [Changesets and the SAP LUW](#changesets-and-the-sap-luw).
- **It changes how your DPC_EXT code is called.** Your methods are invoked once per
  operation inside the batch, in the same work process, within one Gateway request. In
  defer mode a changeset goes to `CHANGESET_PROCESS` as a whole instead - see
  [Changesets and the SAP LUW](#changesets-and-the-sap-luw).

## Structure

A `$batch` body is a MIME multipart document.

- The **outer** multipart (`multipart/mixed; boundary=batch_<id>`) holds *batch parts*.
- A batch part is either a single **retrieve** operation (`GET`) or a **changeset**.
- A **changeset** is a nested multipart (`multipart/mixed; boundary=changeset_<id>`)
  containing one or more **modifying** operations (`POST` / `PUT` / `PATCH` / `MERGE` /
  `DELETE`).
- `GET` operations must **not** appear inside a changeset.

## Request example

Generic values only — adapt the service name, entity sets and fields to your own service.

```http
POST /sap/opu/odata/sap/ZSM_SRV/$batch HTTP/1.1
Host: example.sap.system:44300
Content-Type: multipart/mixed; boundary=batch_example
X-CSRF-Token: <token fetched with X-CSRF-Token: Fetch>
Accept: multipart/mixed

--batch_example
Content-Type: application/http
Content-Transfer-Encoding: binary

GET HeaderSet?$skip=0&$top=20&$select=Key,Description,CreatedOn&$inlinecount=allpages HTTP/1.1
Accept: application/json

--batch_example
Content-Type: multipart/mixed; boundary=changeset_example

--changeset_example
Content-Type: application/http
Content-Transfer-Encoding: binary
Content-ID: 1

POST HeaderSet HTTP/1.1
Content-Type: application/json

{"Key":"","Description":"New entry"}

--changeset_example
Content-Type: application/http
Content-Transfer-Encoding: binary
Content-ID: 2

MERGE HeaderSet('0000000001') HTTP/1.1
Content-Type: application/json

{"Description":"Changed entry"}

--changeset_example--

--batch_example--
```

Notes on the example:

- **`X-CSRF-Token` is required** for `$batch`, because `$batch` is a `POST`. Fetch it first
  with a `GET` carrying `X-CSRF-Token: Fetch`, then send it back on the batch request.
- The `GET` part sits **outside** the changeset; the two modifying operations sit inside it.
- `Content-ID` identifies an operation within a changeset. The OData `$batch` format lets a
  later operation reference a preceding one (`$1`). SAP Gateway resolves such a reference only
  when the changeset is processed as a whole in defer mode (`CHANGESET_PROCESS`, see
  [Changesets and the SAP LUW](#changesets-and-the-sap-luw)); outside defer mode, do not build
  on `$1`.
- Each inner request line is a **relative** URI — no leading slash, no service root.
- A blank line separates each part's MIME headers from the embedded HTTP request, and the
  embedded request's headers from its body. Those blank lines are significant.

> ⚠️ **VERSION-DEPENDENT: Content-ID references.** SAP's page
> [$batch Processing](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/94/a126519eff236ee10000000a445394/content.htm)
> (NW 7.5) says that Content-ID referencing is supported only in defer mode. Check the
> documentation of your `SAP_GWFND` release.

## Response

The response mirrors the structure: `multipart/mixed` with one part per operation, each
containing a full HTTP response (status line, headers, body).

```http
HTTP/1.1 202 Accepted
Content-Type: multipart/mixed; boundary=batchresponse_example

--batchresponse_example
Content-Type: application/http
Content-Transfer-Encoding: binary

HTTP/1.1 200 OK
Content-Type: application/json

{"d":{"results":[ ... ],"__count":"137"}}
...
```

**The outer `202 Accepted` says nothing about whether the individual operations succeeded.**
Each part carries its own status code, and a client must inspect them individually. This is
the most common `$batch` mistake on the client side.

## Changesets and the SAP LUW

A changeset is the point where `$batch` meets ABAP transaction handling, and it is where the
transaction ownership rule differs from a standalone request:

- All operations in a changeset run in **one Gateway request and one work process**.
- **A changeset is an atomic LUW** — all of its operations succeed, or none is persisted.
- **During multi-operation changeset processing the provider must not issue its own
  `COMMIT WORK` or `ROLLBACK WORK` inside individual CRUD operations.** The Gateway changeset
  processing owns the commit/rollback boundary.
- **A premature per-operation commit destroys changeset atomicity.** Once operation 1 has
  committed, a failure in operation 3 can no longer undo it — the client gets an error while
  part of the composite change is already persisted.
- Changeset transaction handling belongs in the **changeset lifecycle** methods of
  `/IWBEP/IF_MGW_APPL_SRV_RUNTIME` (`CHANGESET_BEGIN` / `CHANGESET_END` /
  `CHANGESET_PROCESS`), which own the transaction across the whole changeset, rather than in
  the individual CRUD methods.

By contrast, a **standalone (non-`$batch`) request** calls one CRUD method directly, without
the changeset methods, and the framework commits it after a successful request. The CRUD method
therefore never commits, inside a changeset or outside one
([`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md), Rules 6.1–6.3).
The only commit left to the application is a remote `BAPI_TRANSACTION_COMMIT` on its own
destination, and never inside a changeset with several operations (Rule 6.4).

[`../DPC_EXT/METHODS/CreateDeepEntity.abap`](../DPC_EXT/METHODS/CreateDeepEntity.abap) shows
a create without a commit;
[`../DPC_EXT/METHODS/UpdateEntity.abap`](../DPC_EXT/METHODS/UpdateEntity.abap) commits only on
its remote branch, under the standalone banner.

The root README section
[`../README.md#transaction-handling-sap-luw`](../README.md#transaction-handling-sap-luw)
explains the background.

> ⚠️ **VERSION-DEPENDENT: changeset lifecycle.** Rules 6.1–6.3 describe the order of the
> changeset methods and the commit or rollback after `CHANGESET_END`, read for one release.
> Check the request processing of your `SAP_GWFND` release before relying on it.

### Several operations in one changeset

By default a changeset may hold only one operation. A service that accepts several
operations redefines the changeset methods, as
[`Changeset.abap`](Changeset.abap) shows (Rules 6.2, 9.1, 9.2):

- **`CHANGESET_BEGIN`** accepts several operations only for a combination the provider can
  run as one unit. In the example that is creates of one entity set. Every other changeset
  goes to the default, which rejects more than one operation.
- **`CHANGESET_PROCESS`** receives all operations at once when `CHANGESET_BEGIN` switches
  defer mode on. It reads and checks every payload before the first write, makes one
  business call, and returns one response per operation. It sets no headers and no ETag.
- **`CHANGESET_END`** issues no commit. The framework commits the changeset after it, or
  rolls it back if an operation failed.

> ⚠️ **VERSION-DEPENDENT: defer mode.** `CHANGESET_PROCESS` and `CV_DEFER_MODE` are
> documented from SAP Gateway 2.0 SP 09 onwards (Rule 6.2). Check the documentation of
> your release.

## Testing

- `/IWFND/GW_CLIENT` — has a dedicated multipart/batch mode.
- Browser dev tools — UI5 applications issue `$batch` continuously; the request/response
  bodies are readable directly in the network tab.

## Related

- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — Rules 6.1–6.4 and section 9 on changesets and `$batch`
- [`Changeset.abap`](Changeset.abap) — changeset methods for several creates in defer mode
- [`../README.md#transaction-handling-sap-luw`](../README.md#transaction-handling-sap-luw) — transaction handling in a Gateway service
- [`../ODATA/README.md`](../ODATA/README.md) — OData V2 URI syntax of the inner requests
- [`../DPC_EXT/METHODS/Exception.abap`](../DPC_EXT/METHODS/Exception.abap) — error handling inside an operation
