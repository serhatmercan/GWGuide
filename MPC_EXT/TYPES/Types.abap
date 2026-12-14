*&---------------------------------------------------------------------
*& Deep-entity type definitions - TYPE-DEFINITION FRAGMENT
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& This file is a TYPE-DEFINITION FRAGMENT, not a class. Paste these
*& TYPES into the PUBLIC SECTION of your generated MPC_EXT class, where
*& ts_header / ts_item / ts_object / ts_detail already exist as the
*& structures generated from your entity types.
*&
*& These types are the contract consumed by:
*&   DPC_EXT/METHODS/CreateDeepEntity.abap
*&   DPC_EXT/METHODS/GetExpandedEntity.abap
*&   DPC_EXT/METHODS/GetExpandedEntitySet.abap
*&
*& TWO RULES THAT DECIDE WHETHER A DEEP ENTITY WORKS
*&
*& 1. NAMING - the nested component name must match the NAVIGATION
*&    PROPERTY name of the association in the model, which follows
*&    <Source>To<Target>Nav (GW Rules 2.6, 3.5). Component
*&    "headertoitemnav" serves navigation property "HeaderToItemNav";
*&    "headertoobjectnav" serves "HeaderToObjectNav". The framework is
*&    expected to match the two by name [verify: name-based matching on
*&    your release, GW Rule 3.5]; a mismatch then leaves the children
*&    empty without an error. The technical (ABAP) names of the
*&    navigation properties are what you report in
*&    et_expanded_tech_clauses.
*&
*& 2. CARDINALITY - the ABAP shape must match the association cardinality:
*&      1..n  ->  a nested TABLE      (headertoitemnav, ...)
*&      1..1  ->  a nested STRUCTURE
*&    A 1..1 navigation property backed by a table (or the reverse) fails
*&    at runtime, not at activation.
*&
*& INCLUDE TYPE is a standalone statement: it ends with a period, and the
*& TYPES: chain has to be reopened afterwards. That is why each block
*& below reads BEGIN OF ... / INCLUDE TYPE ... . / TYPES: ... / END OF ...
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated, carrier zcl_zsm_mpc_ext (stand-in ts_header,
*&              ts_item, ts_object and ts_detail in zcl_zsm_mpc)
*&---------------------------------------------------------------------

    " ------------------------------------------------------------------
    " Single-level deep entity:  Header
    "                              +-- HeaderToItemNav    (1..n)
    "                              +-- HeaderToObjectNav  (1..n)
    " Used by CREATE_DEEP_ENTITY and GET_EXPANDED_ENTITY(SET).
    " ------------------------------------------------------------------
    TYPES: BEGIN OF ts_header_deep.
             INCLUDE TYPE ts_header.
    TYPES:   headertoitemnav   TYPE STANDARD TABLE OF ts_item   WITH DEFAULT KEY,
             headertoobjectnav TYPE STANDARD TABLE OF ts_object WITH DEFAULT KEY,
           END OF ts_header_deep.

    TYPES tt_header_deep TYPE STANDARD TABLE OF ts_header_deep WITH DEFAULT KEY.


    " ------------------------------------------------------------------
    " Two-level deep entity:  Header
    "                           +-- HeaderToItemNav          (1..n)
    "                                 +-- ItemToDetailNav    (1..n)
    "
    " Build the innermost level first, then nest outwards. A method that
    " resolves $expand=HeaderToItemNav/ItemToDetailNav itself reports the
    " PATH, with the technical names joined by "/" (GW Rule 4.6):
    "     et_expanded_tech_clauses =
    "       VALUE #( ( `HEADERTOITEMNAV/ITEMTODETAILNAV` ) ).
    " Two separate entries would mean two first-level expands and leave
    " the branch unhandled.
    " ------------------------------------------------------------------
    TYPES: BEGIN OF ts_item_deep.
             INCLUDE TYPE ts_item.
    TYPES:   itemtodetailnav TYPE STANDARD TABLE OF ts_detail WITH DEFAULT KEY,
           END OF ts_item_deep.

    TYPES: BEGIN OF ts_header_deep_multi.
             INCLUDE TYPE ts_header.
    TYPES:   headertoitemnav TYPE STANDARD TABLE OF ts_item_deep WITH DEFAULT KEY,
           END OF ts_header_deep_multi.

    TYPES tt_header_deep_multi TYPE STANDARD TABLE OF ts_header_deep_multi WITH DEFAULT KEY.


    " ------------------------------------------------------------------
    " Variant: a 1..1 navigation property is a nested STRUCTURE, not a
    " table.
    " ------------------------------------------------------------------
    TYPES: BEGIN OF ts_header_deep_single.
             INCLUDE TYPE ts_header.
    TYPES:   headertodetailnav TYPE ts_detail,                                  " 1..1
             headertoitemnav   TYPE STANDARD TABLE OF ts_item WITH DEFAULT KEY, " 1..n
           END OF ts_header_deep_single.
