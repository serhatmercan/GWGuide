# Field-Level Value Help Sources — DDIC Check Tables and Text Tables

Reference for building **custom OData value helps** — either a dedicated `*VHSet`
entity set backed by a `GET_ENTITYSET`, or a `com.sap.vocabularies.Common.v1.ValueList`
vocabulary annotation in `MPC_EXT`.

For each SAP field the table below lists the DDIC **check/selection table** that holds the
allowed values and the **text table** that holds their descriptions — the two pieces you need
to build a key/description value help yourself.

> 📝 **Not listed here.** Custom (`Z`) search helps are out of scope. For a ready SAP-delivered
> search help object, see [`StandardSearchHelps.md`](StandardSearchHelps.md).

All entries are **standard SAP** fields and tables.

> 🔐 **Some sources hold personal data.** User names (`USR21` / `ADRP`) and customers
> (`KNA1`) identify people. A value help over them is a read like any other: check
> authorization, require a filter or a search string, bound the result and project only
> the fields needed to pick an entry (GW Rule 7.5; ABAPGuide Rule 8.8 for logging).

## How to use an entry

Take the material group (`Matkl` / `Wgbez` in the table below) as an example: values live in
`T023`, descriptions in `T023T`.

1. Model a `MaterialGroupVHSet` entity set with the properties `MaterialGroup` (from `MATKL`)
   and `MaterialGroupText` (from `WGBEZ`).
2. Read `T023` joined to `T023T` (on `SPRAS = sy-langu`) in its `GET_ENTITYSET`.
3. Bind it in `MPC_EXT` — see `add_value_help( )` in
   [`../MPC_EXT/METHODS/UtilClass.abap`](../MPC_EXT/METHODS/UtilClass.abap):

```abap
mpc_util->add_value_help( annotation_target = 'ZSM_SRV.Header/MaterialGroup'
                          entity_set_name   = 'MaterialGroupVHSet'
                          key_property      = 'MaterialGroup'
                          text_property     = 'MaterialGroupText' ).
```

For small, stable domains prefer a fixed-value dropdown instead — `set_drop_down_list( )` /
`sap:semantics='fixed-values'` — which avoids a round trip entirely.

## Reference table

| Field | Text Field | Check / Selection Table | Text Table | Description |
|---|---|---|---|---|
| Arbpl | | CRHD | | Work Center |
| Auart | Bezei | T350 | TVAKT | Sales Document Type |
| Auart | Txt30 | | T003P | Order Type |
| Blart | Ltext | T003 | T003T | Document Type |
| Bname | Name_first, Name_last | USR21 | ADRP | User Name |
| Bsart | Batxt | T161 | T161T | Purchasing Document Type |
| Bschl | Ltext | TBSL | TBSLT | **Posting Key** |
| Bukrs | Butxt | T001 | | **Company Code** |
| Bzirk | Bztxt | T171 | T171T | Sales District |
| Eqart | Eartx | T370K | T370K_T | Object Type |
| Eqtyp | Typtx | T370T | T370U | Equipment Type |
| Equnr | Eqktx | EQUI | EQKT | Equipment |
| Extwg | Ewbez | TWEW | TWEWT | External Material Group |
| Fkart | Vtext | TVFK | TVFKT | Billing Type |
| Inco1 | Bezei | TINC | TINCT | Incoterms |
| Ingrp | | T024I | | Maintenance Planner Group |
| Kdgrp | Ktext | T151 | T151T | Customer Group |
| Konda | Vtext | T188 | T188T | Customer Price Group |
| Ktokd | Txt30 | T077X | | Customer Account Group |
| Ktokk | Txt30 | T077Y | | Vendor Account Group |
| Kunnr | Name1 | KNA1 | | Customer |
| Kurst | Curvw | TCURV | TCURW | Exchange Rate Type |
| Land1 | Landx | T005 | T005T | Country / Region Key |
| Lgort | Lgobe | | T001L | **Storage Location** |
| Matkl | Wgbez | T023 | T023T | Material Group |
| Matnr | Maktx | | MAKT | Material |
| Mtart | Mtbez | T134 | T134T | **Material Type** |
| Pltyp | Ptext | T189 | T189T | Price List Type |
| Priok | Tagen | T356 | | Priority |
| Prodh | Vtext | T179 | T179T | Product Hierarchy |
| Pstyp | Ptext | T163Y | | Item Category |
| Stawn | Text1 | T604 | T604T | Commodity Code |
| Tcode | Ttext | TSTC | TSTCT | Transaction Code |
| Tplnr | Pltxt | IFLOT | IFLOTX | Functional Location |
| Traty | Vtext | TVTY | TVTYT | Packaging Material Type |
| Vkbur | Bezei | | TVKBT | Sales Office |
| Vkgrp | Bezei | TVKGR | TVGRT | Sales Group |
| Vkorg | | TVKO | TVKOT | Sales Organization |
| Vtweg | Vtext | TVTW | TVTWT | Distribution Channel |
| Waers | Ktext | TCURC | TCURT | Currency |
| Werks | Name1 | T001W | | **Plant** |

Notes:

- Text tables are language-dependent — always select with `SPRAS = sy-langu` and handle the
  fallback when no text exists in the logon language.
- Where the *Check / Selection Table* column is blank, the values come from the application
  table itself (e.g. `MATNR` from `MARA`, with descriptions in `MAKT`).
- `USR21` maps the user name to an address person number; the name itself is in `ADRP`
  (join on `PERSNUMBER`). `USR02` holds logon data, not the name. A user list usually also
  needs a scope such as dialog users that are not locked - verify the fields in your system.
- `BUT000` / business-partner-based lookups vary by BP role configuration and are not listed
  here; verify the intended role and field in your own system before using one as a value help.

## Related

- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — authorization (section 7) and value helps
- [`StandardSearchHelps.md`](StandardSearchHelps.md) — SAP-delivered search help objects
- [`../MPC_EXT/METHODS/UtilClass.abap`](../MPC_EXT/METHODS/UtilClass.abap) — `add_value_help( )`, `set_drop_down_list( )`
- [`../DPC_EXT/METHODS/GetEntitySet.abap`](../DPC_EXT/METHODS/GetEntitySet.abap) — search-help-backed `GET_ENTITYSET`
