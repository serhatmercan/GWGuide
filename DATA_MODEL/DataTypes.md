# Data Types — Dates, Times, Decimals and Amounts in OData V2

How ABAP values travel as OData V2 Edm types: the literal in the URI, the form in a JSON
payload, and the traps between SEGW, the DPC and a UI5 consumer. The protocol facts come from
the OData Version 2.0 specification on odata.org (pages "Overview" and "JSON Format") and from
SAP's catalogue "SAP Annotations for OData Version 2.0" (repository SAP/odata-vocabularies on
GitHub); each section names its source. What comes only from practice is marked **[verify]**.

| ABAP type | Edm type | URI literal | JSON (V2) | Trap |
|---|---|---|---|---|
| `DATS` | `Edm.DateTime` | `datetime'2026-12-30T00:00'` | `"/Date(1798588800000)/"` | the day shifts in a UI5 app without the date-only format |
| `TIMS` | `Edm.Time` | `time'PT13H20M'` | a JSON string | a duration, not a time of day with a zone |
| `TIMESTAMP` (`DEC 15`) | `Edm.DateTimeOffset` or `Edm.DateTime` **[verify]** | `datetimeoffset'2002-10-10T17:00:00Z'` | a JSON string | `Edm.DateTime` carries no offset |
| `DEC`, `CURR`, `QUAN` | `Edm.Decimal` | `2.345M` | a JSON string | not a JSON number |
| `INT8` | `Edm.Int64` | `64L` | a JSON string | not a JSON number |
| `CURR` with its currency | `Edm.Decimal` and `sap:unit` | as `Edm.Decimal` | as `Edm.Decimal` | currencies without two decimals |
| `CHAR` with a conversion exit | `Edm.String` | `'…'` | a JSON string | external vs internal format |

The URI and JSON columns follow the specification. The ABAP-to-Edm pairs are the usual ones;
which Edm type SEGW proposes when it imports a DDIC structure **[verify]** in your release.

## `Edm.DateTime` and `Edm.DateTimeOffset`

The specification ("Overview") defines `Edm.DateTime` as a date and time **without** an offset;
its literal is `datetime'yyyy-mm-ddThh:mm[:ss[.fffffff]]'`. `Edm.DateTimeOffset` is a date and
time with an offset in minutes from GMT; its literal is `datetimeoffset'…'`, for example
`datetimeoffset'2002-10-10T17:00:00Z'`.

```
HeaderSet?$filter=CreatedOn eq datetime'2026-12-30T00:00'
HeaderSet?$filter=ChangedAt ge datetimeoffset'2026-12-30T08:00:00Z'
```

Use `Edm.DateTimeOffset` when the value is a point in time that users in several time zones
see; use `Edm.DateTime` for a calendar date. Which type SEGW proposes for a `TIMESTAMP` field
of a DDIC structure **[verify]** in your release.

## Forms in JSON

The specification ("JSON Format") writes `Edm.DateTime` as `"/Date(<ticks>)/"`, where
`<ticks>` is the number of milliseconds since midnight, 1 January 1970; an offset may follow
the ticks. `2026-12-30T00:00` is `"/Date(1798588800000)/"`. `Edm.DateTimeOffset` and
`Edm.Time` are their URI literal forms written as JSON strings.

```json
{ "d": { "Key": "1", "CreatedOn": "/Date(1798588800000)/", "Amount": "1250.50", "Currency": "EUR" } }
```

## Date-only values: `sap:display-format="Date"`

SAP's annotation catalogue says that `sap:display-format="Date"` means that only the date part
of an `Edm.DateTime` value is relevant. Set it in `DEFINE` for every `DATS` property, as
[`../MPC_EXT/METHODS/Define.abap`](../MPC_EXT/METHODS/Define.abap) (display format) and
`set_display_date( )` in [`../MPC_EXT/METHODS/UtilClass.abap`](../MPC_EXT/METHODS/UtilClass.abap)
do. The catalogue does not say what the time part must be; send `00:00` **[verify]**.

> ⚠️ **A date can move by one day in UI5.** A V2 date without a time is in UTC. Bound without
> the date-only constraint, it shows the day before for users west of UTC
> ([UIGuide Rule 10.5](https://github.com/serhatmercan/UIGuide/blob/master/DOCS/UI-Development-Rules.md#105-format-dates-numbers-and-amounts-with-locale-aware-types-not-by-hand)).
> The service side of the fix is `sap:display-format="Date"`; the UI side binds with
> `displayFormat: 'Date'`.

## `TIMS` and `Edm.Time`

The literal of `Edm.Time` is a duration, `time'PT13H20M'` ("Overview"); in JSON it is a string
("JSON Format"). It has no date and no time zone. A UI5 V2 model keeps it as an object with
milliseconds
([UIGuide Rule 7.7](https://github.com/serhatmercan/UIGuide/blob/master/DOCS/UI-Development-Rules.md#77-send-clean-payloads-no-__metadata-values-in-the-format-of-their-edm-type)).
A time of day that must be read in a time zone belongs in an `Edm.DateTimeOffset` instead.

## `Edm.Decimal` and `Edm.Int64` as text

In the URI, a decimal carries the suffix `M` (`2.345M`) and a 64-bit integer the suffix `L`
(`64L`) ("Overview"). In JSON both are strings, not numbers ("JSON Format"). A consumer that
sends `12.5` as a JSON number for an `Edm.Decimal` sends the wrong type; UI5 keeps both types as
strings (UIGuide Rule 7.7).

```
HeaderSet?$filter=Amount gt 1000.00M
```

## Amounts with `sap:unit`

`sap:unit` on an amount names the property that holds its currency code or unit of measure, and
that property should hold an ISO code; mark it with `sap:semantics="currency-code"` or
`"unit-of-measure"` (SAP's annotation catalogue). The SEGW column `Unit Property Name`
([`README.md`](README.md)) and `set_as_unit( )` in
[`../MPC_EXT/METHODS/UtilClass.abap`](../MPC_EXT/METHODS/UtilClass.abap) set it. Send the amount
and its currency together; an amount without its currency has no meaning.

> ⚠️ **Currencies without two decimals.** SAP's feature overview says that conversions done in
> ABAP are handled implicitly for some conversion routines, such as for currencies
> ([OData in SAP Gateway - Feature Overview](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/97/422751c639276ee10000000a445394/content.htm)).
> It does not say which values change. In ABAP, a `CURR` amount of a currency with no or three
> decimal places is stored with a shifted decimal point **[verify]**; whether the service sends
> the stored or the real value depends on the property and its conversion **[verify]**. Test
> with such a currency before you rely on it.

## Conversion exits outside the key

GW Rule 4.4 covers keys: `get_converted_keys( )` converts them according to their properties.
Non-key properties and filter values have the same question:

- **Properties bound to a data element with a conversion exit.** SAP's page on redefining a
  service says that conversion exits work without code changes for properties added there
  ([Extending an OData Service Using Service Builder](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/c9/72141b977a4182930c192bfaf2c0b1/content.htm)).
  For a property that must travel unchanged, switch the conversion off in `DEFINE` with
  `disable_conversion( )`, as [`../MPC_EXT/METHODS/Define.abap`](../MPC_EXT/METHODS/Define.abap)
  does for `Amount`.
- **Filter values.** Build ranges with `convert_select_option( )` of the filter object, as
  [`../DPC_EXT/METHODS/GetEntitySet.abap`](../DPC_EXT/METHODS/GetEntitySet.abap) Example 2 does;
  its comment says that the method applies the conversion exit **[verify]**. A filter value
  without a match converts to an empty range, which must not select every row (GW Rule 7.3).

> ⚠️ **VERSION-DEPENDENT: conversion of properties and filter values.** The SAP pages above are
> for NW 7.5. Check a property with a conversion exit (for example `ALPHA`) in a read and in a
> `$filter` on your release.

## Related

- [`README.md`](README.md) — the SEGW columns for Edm type, precision and unit property
- [`../ODATA/README.md`](../ODATA/README.md) — key and literal syntax in the URI
- [`../MPC_EXT/METHODS/Define.abap`](../MPC_EXT/METHODS/Define.abap) — display format, unit and conversion in `DEFINE`
- [`../DPC_EXT/METHODS/GetEntitySet.abap`](../DPC_EXT/METHODS/GetEntitySet.abap) — filter values as ranges
- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — Rules 4.4 and 7.3
