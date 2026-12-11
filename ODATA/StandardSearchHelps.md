# Standard SAP Search Helps — SHLP Sources for OData Value Helps

SAP-delivered elementary and collective search helps (`SE11` → Search help) that can back an
OData value help. Several are keyed together with a related field — e.g. plant plus material,
or sales organisation plus distribution channel — which is exactly what a dependent
(cascading) value help needs.

All entries are **standard SAP objects**. Nothing here is customer-specific.

## Two ways to use these

**1. Call the search help from a `GET_ENTITYSET`.** The SEGW-generated DPC exposes
`/IWBEP/IF_SB_GENDPC_SHLP_DATA~GET_SEARCH_HELP_VALUES( )`, which runs a DDIC search help
including its search-help exit and returns a flat result list. See the value-help example in
[`../DPC_EXT/METHODS/GetEntitySet.abap`](../DPC_EXT/METHODS/GetEntitySet.abap).

**2. Read the underlying tables yourself** and expose them as a `*ValueHelpSet` — usually
simpler and easier to page. The check/text tables are listed in
[`ValueHelpSources.md`](ValueHelpSources.md).

Either way, bind the result to the consuming property with a `ValueList` annotation in
`MPC_EXT`.

> 🔐 **Authorization.** A search help does not carry the calling application's business
> authorization: exposed over OData, its data is reachable by anyone who can reach the service.
> This matters most for personnel and partner data (GW Rule 7.1; root README
> [`../README.md#security--authorization-boundary`](../README.md#security--authorization-boundary)).

## Reference table

| Field(s) | Search Help | Description |
|---|---|---|
| Auart | H_TVAK | Order Types |
| Aufnr | ORDEA | Order — Controlling Area & Order Group |
| Banfn | MBANA | Purchase Requisitions per Asset |
| Bsart | H_T161 | Purchasing Document Type |
| Bukrs | H_T001 | Company Code |
| Bu_Partner | BUPAP | Business Partner |
| Bzirk | H_T171 | Sales District |
| Charg | H_MCHA | Material & Plant & Batch |
| Ebeln | MEKKA | Purchasing Documents per Asset |
| Ekgrp | H_T024 | Purchasing Group |
| Ekorg | H_T024E | Purchasing Organization |
| Fkart | H_TVFK | Billing Type |
| Gsber | H_TGSB | Business Area |
| Katr1 | H_TVK1 | Customer Attribute 1 |
| Kdgrp | H_T151 | Customer Group |
| Ktgrd | H_TVKT | Account Assignment Group for Customer |
| Ktokd | H_T077D | Customer Account Group |
| Kunnr | DEBIA | Customer (by sales area) |
| Kunnr | H_KNA1 | Customer from KNA1 (no plant restriction) |
| Lgort | H_T001L_ | Storage Location |
| Lgort, Werks | H_T001L_OLD | Storage Location per Plant |
| Lifnr | KREDA | Vendor |
| Matkl | H_T023 | Material Group |
| Matnr | MAT0M | Material |
| Mbrsh | H_T137 | Industry Sector |
| Mseh3, Msehi | H_T006 | Unit of Measure |
| Mtart | H_T134 | Material Type |
| Pernr | EWAPERNR | Personnel Number (with name) |
| Saknr, Hkont | SAKO_CORE | G/L Account |
| Spart, Vkorg | H_TVTA | Division per Sales Organization |
| Spras | H_T002 | Language Key |
| Vbeln | F4_VBAK | Sales Document |
| Vkbur, Vkorg | H_TVKBZ / H_TVBUR | Sales Office |
| Vkgrp, Vkbur | H_TVBVK | Sales Group per Sales Office |
| Vkorg | H_TVKO | Sales Organization |
| Vkorg, Bukrs | FAGL_ELM_VKORG_BUKRS | Sales Organization with Company Code |
| Vtweg | H_TVTW | Distribution Channel |
| Vtweg, Vkorg | H_TVKOV | Distribution Channel per Sales Organization |
| Waers | FC_WAERS | Currency |
| Werks | H_T001W | Plant |
| Werks | H_NAME1 | Plant (by name) |

Notes:

- Names beginning `H_` are typically SAP's help views over the corresponding check table.
- Collective search helps (e.g. `MAT0M`, `DEBIA`) contain several elementary search helps;
  which one applies depends on the calling context and on search-help exits.
- Result fields and search-help exits vary by release and by industry solution — **check the
  actual search help in `SE11` in your own system** before mapping its result list into entity
  properties.
- `Pernr` / `EWAPERNR` returns personal data. Treat it accordingly.

## Related

- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — authorization (section 7) and value helps
- [`ValueHelpSources.md`](ValueHelpSources.md) — underlying check and text tables
- [`../DPC_EXT/METHODS/GetEntitySet.abap`](../DPC_EXT/METHODS/GetEntitySet.abap) — `GET_SEARCH_HELP_VALUES( )` example
- [`../MPC_EXT/METHODS/UtilClass.abap`](../MPC_EXT/METHODS/UtilClass.abap) — `add_value_help( )`
