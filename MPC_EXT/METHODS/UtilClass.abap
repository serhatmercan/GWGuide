*&---------------------------------------------------------------------
*& ZCL_ZSM_MPC_UTIL - reusable MPC_EXT annotation helper
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Wraps the repetitive /IWBEP MED annotation calls used from an MPC_EXT
*& DEFINE method: labels, semantics, display formats, filter restrictions,
*& value help, media, tree-table annotations.
*&
*& This file IS a complete class definition + implementation - unlike most
*& other files in this repository, which are cookbook method bodies.
*& See Define.abap for how it is called.
*&
*& EXCEPTION STRATEGY - FAIL LOUD
*& No method catches /IWBEP/CX_MGW_MED_EXCEPTION. The methods that can
*& raise it declare it with RAISING and let it propagate; add_value_help
*& works on the vocabulary model and declares no exception. A MED
*& exception means a modelling name does not exist - a typo in an
*& entity, property or function import name. Swallowing it produces a
*& service that ACTIVATES SUCCESSFULLY with silently incomplete
*& metadata, and the failure only surfaces much later as "the value help
*& doesn't appear" or "the field isn't filterable", with nothing
*& pointing at DEFINE. Let DEFINE decide how to handle it - see
*& Define.abap.
*&
*& All working variables are method-local on purpose: shared instance
*& attributes used as scratch space make each method depend on what ran
*& before it, and can silently annotate the wrong entity.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14,
*&              activated as class zcl_zsm_mpc_util
*&---------------------------------------------------------------------

CLASS zcl_zsm_mpc_util DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    METHODS constructor
      IMPORTING model            TYPE REF TO /iwbep/if_mgw_odata_model
                vocabulary_model TYPE REF TO /iwbep/if_mgw_vocan_model.

    "! Vocabulary annotation com.sap.vocabularies.Common.v1.ValueList.
    "! @parameter annotation_target | <Namespace>.<EntityType>/<Property>
    "! @parameter entity_set_name   | entity set that provides the values
    "! @parameter key_property      | property carrying the KEY - bound InOut
    "! @parameter text_property     | property carrying the DESCRIPTION - display only
    METHODS add_value_help
      IMPORTING annotation_target TYPE /iwbep/mgw_med_vocan_target
                entity_set_name   TYPE string
                key_property      TYPE string
                text_property     TYPE string.

    " include_name and dummy_field carry the framework's own types:
    " add_auto_expand_include( ) takes a string and a fieldname.
    METHODS add_auto_expand_include
      IMPORTING entity_name      TYPE /iwbep/med_external_name
                include_name     TYPE string
                dummy_field      TYPE fieldname
                bind_conversions TYPE abap_bool DEFAULT abap_true
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_as_email
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:text - pairs a key property with its description property.
    METHODS set_as_text
      IMPORTING entity_name          TYPE /iwbep/med_external_name
                property             TYPE /iwbep/med_external_name
                description_property TYPE /iwbep/med_annotation_value
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:unit - pairs an amount/quantity property with its unit property.
    METHODS set_as_unit
      IMPORTING entity_name   TYPE /iwbep/med_external_name
                property      TYPE /iwbep/med_external_name
                unit_property TYPE /iwbep/med_annotation_value
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_disable_conversion_exit
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_display_date
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_display_non_negative
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_display_upper_case
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Fixed-value dropdown: property-level value list + entity-set-level
    "! sap:semantics='fixed-values'. For small, stable domains this avoids
    "! a value-help round trip entirely.
    METHODS set_drop_down_list
      IMPORTING entity_name          TYPE /iwbep/med_external_name
                entity_set_name      TYPE /iwbep/med_external_name
                property             TYPE /iwbep/med_external_name
                description_property TYPE /iwbep/med_annotation_value
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_filterable
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
                filterable  TYPE abap_bool DEFAULT abap_true
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:filter-restriction='interval' - the UI offers a from/to range.
    METHODS set_filter_interval
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:filter-restriction='multi-value' - several discrete values.
    METHODS set_filter_multi_value
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:filter-restriction='single-value' - exactly one value.
    METHODS set_filter_single
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:required-in-filter='true' - tells the consumer in $metadata
    "! that this filter is expected. It is a hint, not a server-side
    "! guard: the DPC must still bound the read (GW Rule 11.2).
    METHODS set_required_filter
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! sap:applicable-path - the named property decides at runtime whether
    "! the function import is offered.
    METHODS set_applicable_path
      IMPORTING function_import TYPE /iwbep/med_external_name
                property        TYPE /iwbep/med_annotation_value
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Makes a function import input parameter optional.
    METHODS set_function_import_nullable
      IMPORTING function_import TYPE /iwbep/med_external_name
                parameter_name  TYPE /iwbep/med_external_name
                nullable        TYPE abap_bool DEFAULT abap_true
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Static sap:label. Not translatable - prefer
    "! set_label_from_text_element( ) in productive code.
    METHODS set_label
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
                label       TYPE /iwbep/med_annotation_value
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Translatable label taken from a text symbol of text_symbol_owner.
    "! Deliberately does NOT also add a static sap:label - that would
    "! override the translatable text and defeat the purpose.
    METHODS set_label_from_text_element
      IMPORTING text_symbol_owner TYPE REF TO object
                entity_name       TYPE /iwbep/med_external_name
                property          TYPE /iwbep/med_external_name
                text_symbol       TYPE textpoolky
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Turns the entity type into a media resource ($value endpoint) and
    "! marks the property that carries the MIME type.
    METHODS set_media
      IMPORTING entity_name        TYPE /iwbep/med_external_name
                mime_type_property TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Renames a property in the external (OData) model.
    METHODS set_name
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
                new_name    TYPE /iwbep/med_external_name
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_sortable
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
                sortable    TYPE abap_bool DEFAULT abap_true
      RAISING   /iwbep/cx_mgw_med_exception.

    METHODS set_updatable
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
                updatable   TYPE abap_bool DEFAULT abap_true
      RAISING   /iwbep/cx_mgw_med_exception.

    "! The five sap:hierarchy-* annotations that drive a UI5 TreeTable.
    "! All of them reference the SAME node-id property.
    METHODS set_tree_table_properties
      IMPORTING entity_name               TYPE /iwbep/med_external_name
                node_id_property          TYPE /iwbep/med_external_name
                level_property            TYPE /iwbep/med_external_name
                parent_node_property      TYPE /iwbep/med_external_name
                drill_state_property      TYPE /iwbep/med_external_name
                descendant_count_property TYPE /iwbep/med_external_name OPTIONAL
      RAISING   /iwbep/cx_mgw_med_exception.

  PRIVATE SECTION.

    CONSTANTS sap_namespace                  TYPE /iwbep/med_anno_namespace   VALUE 'sap' ##NO_TEXT.

    CONSTANTS applicable_path                TYPE /iwbep/med_annotation_key   VALUE 'applicable-path' ##NO_TEXT.
    CONSTANTS display_format                 TYPE /iwbep/med_annotation_key   VALUE 'display-format' ##NO_TEXT.
    CONSTANTS filter_restriction             TYPE /iwbep/med_annotation_key   VALUE 'filter-restriction' ##NO_TEXT.
    CONSTANTS label_annotation               TYPE /iwbep/med_annotation_key   VALUE 'label' ##NO_TEXT.
    CONSTANTS required_in_filter             TYPE /iwbep/med_annotation_key   VALUE 'required-in-filter' ##NO_TEXT.
    CONSTANTS semantics                      TYPE /iwbep/med_annotation_key   VALUE 'semantics' ##NO_TEXT.
    CONSTANTS text_annotation                TYPE /iwbep/med_annotation_key   VALUE 'text' ##NO_TEXT.
    CONSTANTS unit_annotation                TYPE /iwbep/med_annotation_key   VALUE 'unit' ##NO_TEXT.

    CONSTANTS hierarchy_node_for             TYPE /iwbep/med_annotation_key   VALUE 'hierarchy-node-for' ##NO_TEXT.
    CONSTANTS hierarchy_level_for            TYPE /iwbep/med_annotation_key   VALUE 'hierarchy-level-for' ##NO_TEXT.
    CONSTANTS hierarchy_parent_node_for      TYPE /iwbep/med_annotation_key   VALUE 'hierarchy-parent-node-for' ##NO_TEXT.
    CONSTANTS hierarchy_drill_state_for      TYPE /iwbep/med_annotation_key   VALUE 'hierarchy-drill-state-for' ##NO_TEXT.
    CONSTANTS hierarchy_descendant_count_for TYPE /iwbep/med_annotation_key   VALUE 'hierarchy-node-descendant-count-for' ##NO_TEXT.

    CONSTANTS date_display                   TYPE /iwbep/med_annotation_value VALUE 'Date' ##NO_TEXT.
    CONSTANTS email_semantics                TYPE /iwbep/med_annotation_value VALUE 'email' ##NO_TEXT.
    CONSTANTS fixed_values_semantics         TYPE /iwbep/med_annotation_value VALUE 'fixed-values' ##NO_TEXT.
    CONSTANTS interval_restriction           TYPE /iwbep/med_annotation_value VALUE 'interval' ##NO_TEXT.
    CONSTANTS multi_value_restriction        TYPE /iwbep/med_annotation_value VALUE 'multi-value' ##NO_TEXT.
    CONSTANTS non_negative_display           TYPE /iwbep/med_annotation_value VALUE 'NonNegative' ##NO_TEXT.
    CONSTANTS single_value_restriction       TYPE /iwbep/med_annotation_value VALUE 'single-value' ##NO_TEXT.
    CONSTANTS true_literal                   TYPE /iwbep/med_annotation_value VALUE 'true' ##NO_TEXT.
    CONSTANTS upper_case_display             TYPE /iwbep/med_annotation_value VALUE 'UpperCase' ##NO_TEXT.

    DATA odata_model                 TYPE REF TO /iwbep/if_mgw_odata_model.
    DATA vocabulary_annotation_model TYPE REF TO /iwbep/if_mgw_vocan_model.

    "! Convenience: fetch a property reference in one step.
    METHODS get_property
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RETURNING VALUE(result) TYPE REF TO /iwbep/if_mgw_odata_property
      RAISING   /iwbep/cx_mgw_med_exception.

    "! Convenience: fetch a property and create its sap: annotation.
    METHODS get_sap_annotation
      IMPORTING entity_name TYPE /iwbep/med_external_name
                property    TYPE /iwbep/med_external_name
      RETURNING VALUE(result) TYPE REF TO /iwbep/if_mgw_odata_annotation
      RAISING   /iwbep/cx_mgw_med_exception.

ENDCLASS.


CLASS zcl_zsm_mpc_util IMPLEMENTATION.

  METHOD constructor.
    odata_model                 = model.
    vocabulary_annotation_model = vocabulary_model.
  ENDMETHOD.


  METHOD get_property.
    result = odata_model->get_entity_type( iv_entity_name = entity_name
                          )->get_property( iv_property_name = property ).
  ENDMETHOD.


  METHOD get_sap_annotation.
    result = get_property( entity_name = entity_name
                           property    = property
             )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace ).
  ENDMETHOD.


  METHOD add_value_help.
    " Builds:
    "   <Annotation Term="com.sap.vocabularies.Common.v1.ValueList">
    "     <Record>
    "       <PropertyValue Property="CollectionPath" String="<entity set>"/>
    "       <PropertyValue Property="Parameters">
    "         <Collection>
    "           <Record Type="...ValueListParameterInOut">
    "             <PropertyValue Property="LocalDataProperty" PropertyPath="<key>"/>
    "             <PropertyValue Property="ValueListProperty" String="<key>"/>
    "           </Record>
    "           <Record Type="...ValueListParameterDisplayOnly">
    "             <PropertyValue Property="ValueListProperty" String="<text>"/>
    "           </Record>
    "
    " The InOut record is what writes the SELECTED VALUE back into the
    " field being value-helped, so it must bind the KEY property - binding
    " the text here would write the description into the key field.
    " The DisplayOnly record adds the description column to the dialog.

    DATA(target)                = vocabulary_annotation_model->create_annotations_target( annotation_target ).
    DATA(value_list_annotation) = target->create_annotation( iv_term = 'com.sap.vocabularies.Common.v1.ValueList' ).
    DATA(value_list_record)     = value_list_annotation->create_record( ).

    " Which entity set provides the values.
    value_list_record->create_property( 'CollectionPath' )->create_simple_value( )->set_string( entity_set_name ).

    DATA(parameter_collection) = value_list_record->create_property( 'Parameters' )->create_collection( ).

    " InOut - the KEY.
    DATA(in_out_parameter) = parameter_collection->create_record( 'com.sap.vocabularies.Common.v1.ValueListParameterInOut' ).
    in_out_parameter->create_property( 'LocalDataProperty' )->create_simple_value( )->set_property_path( key_property ).
    in_out_parameter->create_property( 'ValueListProperty' )->create_simple_value( )->set_string( key_property ).

    " DisplayOnly - the DESCRIPTION.
    DATA(display_only_parameter) = parameter_collection->create_record( 'com.sap.vocabularies.Common.v1.ValueListParameterDisplayOnly' ).
    display_only_parameter->create_property( 'ValueListProperty' )->create_simple_value( )->set_string( text_property ).
  ENDMETHOD.


  METHOD add_auto_expand_include.
    odata_model->get_entity_type( iv_entity_name = entity_name
                )->add_auto_expand_include( iv_include_name     = include_name
                                            iv_dummy_field      = dummy_field
                                            iv_bind_conversions = bind_conversions ).
  ENDMETHOD.


  METHOD set_as_email.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = semantics
                iv_value = email_semantics ).
  ENDMETHOD.


  METHOD set_as_text.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = text_annotation
                iv_value = description_property ).
  ENDMETHOD.


  METHOD set_as_unit.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = unit_annotation
                iv_value = unit_property ).
  ENDMETHOD.


  METHOD set_disable_conversion_exit.
    get_property( entity_name = entity_name
                  property    = property )->disable_conversion( ).
  ENDMETHOD.


  METHOD set_display_date.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = display_format
                iv_value = date_display ).
  ENDMETHOD.


  METHOD set_display_non_negative.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = display_format
                iv_value = non_negative_display ).
  ENDMETHOD.


  METHOD set_display_upper_case.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = display_format
                iv_value = upper_case_display ).
  ENDMETHOD.


  METHOD set_drop_down_list.
    " Sets BOTH places on purpose: the property that consumes the value
    " help is flagged as a fixed-value list, and the value-help entity
    " set carries the fixed-values semantics. Define.abap Example 2 shows
    " the two calls separately. Check which of them your consumer
    " evaluates [verify in your system].

    " Property level: the value list is a fixed set.
    get_property( entity_name = entity_name
                  property    = property
        )->set_value_list( /iwbep/if_mgw_odata_property=>gcs_value_list_type_property-fixed_values ).

    " Entity-set level: the set itself holds fixed values.
    odata_model->get_entity_set( entity_set_name
                )->create_annotation( sap_namespace )->add( iv_key   = semantics
                                                            iv_value = fixed_values_semantics ).

    " Pair the key with its description so the UI can show both.
    set_as_text( entity_name          = entity_name
                 property             = property
                 description_property = description_property ).
  ENDMETHOD.


  METHOD set_filterable.
    get_property( entity_name = entity_name
                  property    = property )->set_filterable( filterable ).
  ENDMETHOD.


  METHOD set_filter_interval.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = filter_restriction
                iv_value = interval_restriction ).
  ENDMETHOD.


  METHOD set_filter_multi_value.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = filter_restriction
                iv_value = multi_value_restriction ).
  ENDMETHOD.


  METHOD set_filter_single.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = filter_restriction
                iv_value = single_value_restriction ).
  ENDMETHOD.


  METHOD set_required_filter.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = required_in_filter
                iv_value = true_literal ).
  ENDMETHOD.


  METHOD set_applicable_path.
    odata_model->get_action( iv_action_name = function_import
                )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
                )->add( iv_key   = applicable_path
                        iv_value = property ).
  ENDMETHOD.


  METHOD set_function_import_nullable.
    odata_model->get_action( iv_action_name = function_import
                )->get_input_parameter( iv_name = parameter_name
                )->set_nullable( iv_nullable = nullable ).
  ENDMETHOD.


  METHOD set_label.
    get_sap_annotation( entity_name = entity_name
                        property    = property
        )->add( iv_key   = label_annotation
                iv_value = label ).
  ENDMETHOD.


  METHOD set_label_from_text_element.
    " Translatable label from a text symbol. Deliberately no additional
    " static sap:label here - that would override this and make the text
    " element pointless.
    get_property( entity_name = entity_name
                  property    = property
        )->set_label_from_text_element( iv_text_element_symbol = text_symbol
                                        io_object_ref          = text_symbol_owner ).
  ENDMETHOD.


  METHOD set_media.
    DATA(entity_type) = odata_model->get_entity_type( iv_entity_name = entity_name ).

    " Both calls are needed: set_is_media( ) creates the $value endpoint,
    " set_as_content_type( ) tells Gateway which property carries the MIME
    " type of the returned stream.
    entity_type->set_is_media( iv_is_media = abap_true ).
    entity_type->get_property( iv_property_name = mime_type_property )->set_as_content_type( ).
  ENDMETHOD.


  METHOD set_name.
    get_property( entity_name = entity_name
                  property    = property )->set_name( new_name ).
  ENDMETHOD.


  METHOD set_sortable.
    get_property( entity_name = entity_name
                  property    = property )->set_sortable( sortable ).
  ENDMETHOD.


  METHOD set_updatable.
    get_property( entity_name = entity_name
                  property    = property )->set_updatable( updatable ).
  ENDMETHOD.


  METHOD set_tree_table_properties.
    " Each annotation sits on a DIFFERENT property, but they all reference
    " the SAME node-id property as their value - that is what links the
    " hierarchy together.
    DATA(node_id_value) = CONV /iwbep/med_annotation_value( node_id_property ).

    get_sap_annotation( entity_name = entity_name
                        property    = node_id_property
        )->add( iv_key = hierarchy_node_for iv_value = node_id_value ).

    get_sap_annotation( entity_name = entity_name
                        property    = level_property
        )->add( iv_key = hierarchy_level_for iv_value = node_id_value ).

    get_sap_annotation( entity_name = entity_name
                        property    = parent_node_property
        )->add( iv_key = hierarchy_parent_node_for iv_value = node_id_value ).

    get_sap_annotation( entity_name = entity_name
                        property    = drill_state_property
        )->add( iv_key = hierarchy_drill_state_for iv_value = node_id_value ).

    " Optional - only when the model carries a descendant-count property.
    IF descendant_count_property IS NOT INITIAL.
      get_sap_annotation( entity_name = entity_name
                          property    = descendant_count_property
          )->add( iv_key = hierarchy_descendant_count_for iv_value = node_id_value ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
