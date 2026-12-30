*&---------------------------------------------------------------------
*& MPC_EXT DEFINE - model annotations
*&---------------------------------------------------------------------
*& REFERENCE COOKBOOK - READ BEFORE COPYING
*&
*& Three INDEPENDENT reference implementations of the SAME generated
*& method (DEFINE of the MPC_EXT class). Pick ONE approach - they are not
*& meant to be pasted together. Entity, property and service names are
*& placeholders for your own model.
*&
*&   Example 1  minimal, focused DEFINE
*&   Example 2  annotation catalogue, applied directly
*&   Example 3  the same catalogue behind ZCL_ZSM_MPC_UTIL (UtilClass.abap)
*&
*& Examples 2 and 3 exist as a deliberate raw-vs-helper comparison.
*&
*& ALWAYS call super->define( ) FIRST. Forgetting it discards the
*& generated model and is a classic MPC_EXT bug.
*&
*& EXCEPTION STRATEGY
*& /IWBEP/CX_MGW_MED_EXCEPTION means a modelling name does not exist - a
*& typo in an entity, property or function import name. FAIL LOUD: let
*& the exception propagate, or catch it in one place and assert; never
*& an empty CATCH. An empty handler around the method means the first
*& typo silently skips every remaining annotation, the service still
*& activates, and the metadata is quietly incomplete. The failure then
*& surfaces much later as "the value help doesn't appear", with nothing
*& pointing back at DEFINE.
*&
*& Activation : Standard ABAP (SAP_BASIS 758 SP03), 2026-12-14, each
*&              example activated as DEFINE of a carrier class
*&              inheriting from /iwbep/cl_mgw_push_abs_model:
*&              Example 1 zcl_zsm_mpc_define_minimal
*&              Example 2 zcl_zsm_mpc_7b_define2
*&              Example 3 zcl_zsm_mpc_7b_define
*&---------------------------------------------------------------------


*&---------------------------------------------------------------------
*& Example 1 - minimal DEFINE: render one property as a date
*&---------------------------------------------------------------------
  METHOD define.

    CONSTANTS sap_namespace  TYPE /iwbep/med_anno_namespace   VALUE 'sap' ##NO_TEXT.
    CONSTANTS display_format TYPE /iwbep/med_annotation_key   VALUE 'display-format' ##NO_TEXT.
    CONSTANTS date_display   TYPE /iwbep/med_annotation_value VALUE 'Date' ##NO_TEXT.

    super->define( ).

    TRY.
        DATA(header_entity_type)    = model->get_entity_type( iv_entity_name = 'Header' ).
        DATA(created_on_property)   = header_entity_type->get_property( 'CreatedOn' ).
        DATA(created_on_annotation) = created_on_property->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace ).

        created_on_annotation->add( iv_key   = display_format
                                    iv_value = date_display ).

      CATCH /iwbep/cx_mgw_med_exception INTO DATA(model_error).
        " Do not swallow silently. During development, re-raising or
        " asserting makes a modelling typo visible immediately.
        ASSERT model_error IS NOT BOUND.
    ENDTRY.

  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 2 - annotation catalogue, applied directly in DEFINE
*&
*& A reference list of the annotations this repository uses. Note the
*& groups marked "PICK ONE": several annotations below are MUTUALLY
*& EXCLUSIVE and would produce contradictory metadata if applied to the
*& same property together. Only one option per group is active; the rest
*& are commented out.
*&
*& No TRY/CATCH here, deliberately. The generated DEFINE method is
*& declared to propagate /IWBEP/CX_MGW_MED_EXCEPTION, so a modelling typo
*& surfaces immediately instead of silently skipping the rest of the
*& annotations. Wrapping each block in TRY ... CATCH ... ENDTRY with an
*& empty handler is the anti-pattern this repository warns about.
*& DEFINE is declared RAISING /IWBEP/CX_MGW_MED_EXCEPTION in the
*& abstract superclass /IWBEP/CL_MGW_ABS_MODEL.
*& VERSION-DEPENDENT: DEFINE signature. Check it in your system.
*&---------------------------------------------------------------------
  METHOD define.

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

    super->define( ).

    " =================================================================
    " Value help (vocabulary annotation)
    "
    " The annotation target is <Namespace>.<EntityType>/<Property>, where
    " the namespace is the service's model namespace. Take the namespace
    " from the Schema element of your service's $metadata.
    " =================================================================
    DATA(value_list_target)     = vocab_anno_model->create_annotations_target( 'ZSM_SRV.Header/Key' ).
    DATA(value_list_annotation) = value_list_target->create_annotation( iv_term = 'com.sap.vocabularies.Common.v1.ValueList' ).
    DATA(value_list_record)     = value_list_annotation->create_record( ).

    value_list_record->create_property( 'CollectionPath' )->create_simple_value( )->set_string( 'KeyVHSet' ).

    DATA(parameter_collection) = value_list_record->create_property( 'Parameters' )->create_collection( ).

    " InOut binds the KEY - this record writes the selected value back
    " into the field being value-helped.
    DATA(in_out_parameter) = parameter_collection->create_record(
                                 'com.sap.vocabularies.Common.v1.ValueListParameterInOut' ).
    in_out_parameter->create_property( 'LocalDataProperty' )->create_simple_value( )->set_property_path( 'Key' ).
    in_out_parameter->create_property( 'ValueListProperty' )->create_simple_value( )->set_string( 'Key' ).

    " DisplayOnly adds the description column to the dialog.
    DATA(display_only_parameter) = parameter_collection->create_record(
                                       'com.sap.vocabularies.Common.v1.ValueListParameterDisplayOnly' ).
    display_only_parameter->create_property( 'ValueListProperty' )->create_simple_value( )->set_string( 'Text' ).


    " =================================================================
    " Semantics
    " =================================================================
    model->get_entity_type( 'Header' )->get_property( 'Email'
         )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
         )->add( iv_key = semantics iv_value = email_semantics ).

    " Key + description pairing.
    model->get_entity_type( 'Header' )->get_property( 'Key'
         )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
         )->add( iv_key = text_annotation iv_value = 'Description' ).

    " Amount + unit pairing.
    model->get_entity_type( 'Header' )->get_property( 'Amount'
         )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
         )->add( iv_key = unit_annotation iv_value = 'Currency' ).

    " =================================================================
    " Display format - PICK ONE per property. These are mutually
    " exclusive; applying several to one property is contradictory.
    " =================================================================
    DATA(created_on_annotation) = model->get_entity_type( 'Header' )->get_property( 'CreatedOn'
                                       )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace ).

    created_on_annotation->add( iv_key = display_format iv_value = date_display ).               " date only
*        created_on_annotation->add( iv_key = display_format iv_value = non_negative_display ).  " no minus sign
*        created_on_annotation->add( iv_key = display_format iv_value = upper_case_display ).    " upper case


    " Suppress the conversion exit for a property (raw internal value).
    model->get_entity_type( 'Header' )->get_property( 'Amount' )->disable_conversion( ).

    " =================================================================
    " Filter restrictions - PICK ONE per property.
    " =================================================================
    DATA(key_annotation) = model->get_entity_type( 'Header' )->get_property( 'Key'
                                )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace ).

    key_annotation->add( iv_key = filter_restriction iv_value = single_value_restriction ).      " exactly one value
*        key_annotation->add( iv_key = filter_restriction iv_value = multi_value_restriction ).  " several values
*        key_annotation->add( iv_key = filter_restriction iv_value = interval_restriction ).     " from / to range

    " Independent of the restriction above: tell the consumer in
    " $metadata that this filter is expected. A hint, not a server-side
    " guard - the DPC must still bound the read (GW Rule 11.2).
    key_annotation->add( iv_key = required_in_filter iv_value = true_literal ).


    " =================================================================
    " Property flags
    " =================================================================
    DATA(key_property) = model->get_entity_type( 'Header' )->get_property( 'Key' ).

    key_property->set_filterable( abap_true ).
    key_property->set_sortable( abap_true ).
    key_property->set_updatable( abap_true ).

    " Rename a property in the external model.
*        key_property->set_name( 'KeyId' ).


    " Entity-SET level flags shape what a Fiori UI renders (Create /
    " Delete buttons, paging). They are METADATA, not security - a direct
    " HTTP request is unaffected. Enforce authorization in DPC_EXT.
    DATA(header_set) = model->get_entity_set( 'HeaderSet' ).

    header_set->set_creatable( abap_true ).
    header_set->set_updatable( abap_true ).
    header_set->set_deletable( abap_false ).
    header_set->set_pageable( abap_true ).


    " =================================================================
    " Labels - from a text element or from the data element, never from
    " a literal (GW Rule 3.2). A text element is translatable; a literal
    " label is not.
    " =================================================================
    DATA(label_property) = model->get_entity_type( 'Header' )->get_property( 'Key' ).

    " Translatable - text symbol 001 of this class: maintain it in the
    " class's text elements (ID 001, the label text) and translate it there.
    label_property->set_label_from_text_element( iv_text_element_symbol = '001'
                                                 io_object_ref          = me ).

    " WRONG - DO NOT COPY.
    " A literal label is not translatable (GW Rule 3.2).
*        label_property->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
*                      )->add( iv_key = label_annotation iv_value = 'Key' ).


    " =================================================================
    " Fixed-value dropdown - two places: the consuming property and the
    " value-help entity set. UtilClass.abap set_drop_down_list sets both;
    " check which your consumer evaluates [verify in your system].
    " =================================================================
    " Property level.
    model->get_entity_type( 'Header' )->get_property( 'Status'
         )->set_value_list( /iwbep/if_mgw_odata_property=>gcs_value_list_type_property-fixed_values ).

    " Entity-set level.
*        model->get_entity_set( 'StatusVHSet' )->create_annotation( sap_namespace
*             )->add( iv_key = semantics iv_value = fixed_values_semantics ).


    " =================================================================
    " Media resource - both calls are required.
    " set_is_media( ) creates the $value endpoint; set_as_content_type( )
    " marks the property carrying the MIME type of the stream.
    " =================================================================
    DATA(document_entity_type) = model->get_entity_type( 'Document' ).

    document_entity_type->set_is_media( iv_is_media = abap_true ).
    document_entity_type->get_property( iv_property_name = 'MimeType' )->set_as_content_type( ).


    " Include a structure and auto-expand its fields into the entity type.
    model->get_entity_type( 'Header' )->add_auto_expand_include( iv_include_name     = 'ZSM_S_HEADER_ATTRIBUTES'
                                                                 iv_dummy_field      = 'DUMMY'
                                                                 iv_bind_conversions = abap_true ).

    " =================================================================
    " Function import annotations
    " =================================================================
    DATA(function_import) = model->get_action( iv_action_name = 'GetPersonnelInformation' ).

    " sap:applicable-path - the named property decides at runtime
    " whether the function import is offered to the user.
    function_import->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
                   )->add( iv_key = applicable_path iv_value = 'IsReleasable' ).

    " Make an input parameter optional.
    function_import->get_input_parameter( iv_name = 'Id' )->set_nullable( iv_nullable = abap_true ).


    " =================================================================
    " Tree table (UI5 TreeTable) - five annotations on five DIFFERENT
    " properties, all referencing the SAME node-id property.
    " =================================================================
    DATA(tree_entity_type) = model->get_entity_type( 'Header' ).

    tree_entity_type->get_property( 'NodeId' )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
          )->add( iv_key = hierarchy_node_for iv_value = 'NodeId' ).

    tree_entity_type->get_property( 'Level' )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
          )->add( iv_key = hierarchy_level_for iv_value = 'NodeId' ).

    tree_entity_type->get_property( 'ParentNodeId' )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
          )->add( iv_key = hierarchy_parent_node_for iv_value = 'NodeId' ).

    tree_entity_type->get_property( 'DrillState' )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
          )->add( iv_key = hierarchy_drill_state_for iv_value = 'NodeId' ).

    " Optional - number of descendants below the node.
    tree_entity_type->get_property( 'Magnitude' )->/iwbep/if_mgw_odata_annotatabl~create_annotation( sap_namespace
          )->add( iv_key = hierarchy_descendant_count_for iv_value = 'NodeId' ).


  ENDMETHOD.


*&---------------------------------------------------------------------
*& Example 3 - the same catalogue behind ZCL_ZSM_MPC_UTIL
*&
*& The annotations of example 2 with the boilerplate removed, except the
*& HeaderSet flags (creatable, updatable, deletable, pageable) and
*& add_auto_expand_include( ), which this example does not call. The
*& helper propagates /IWBEP/CX_MGW_MED_EXCEPTION (fail loud) so a
*& modelling typo is visible here rather than silently skipped - see
*& UtilClass.abap.
*&---------------------------------------------------------------------
  METHOD define.

    super->define( ).

    DATA(mpc_util) = NEW zcl_zsm_mpc_util( model            = model
                                           vocabulary_model = vocab_anno_model ).

    TRY.
        " Value help - key_property is bound InOut, text_property is shown.
        mpc_util->add_value_help( annotation_target = 'ZSM_SRV.Header/Key'
                                  entity_set_name   = 'KeyVHSet'
                                  key_property      = 'Key'
                                  text_property     = 'Text' ).

        " Semantics
        mpc_util->set_as_email( entity_name = 'Header'
                                property    = 'Email' ).

        mpc_util->set_as_text( entity_name          = 'Header'
                               property             = 'Key'
                               description_property = 'Description' ).

        mpc_util->set_as_unit( entity_name   = 'Header'
                               property      = 'Amount'
                               unit_property = 'Currency' ).

        " Display
        mpc_util->set_display_date( entity_name = 'Header'
                                    property    = 'CreatedOn' ).

        mpc_util->set_disable_conversion_exit( entity_name = 'Header'
                                               property    = 'Amount' ).

        " Filters - pick one restriction per property
        mpc_util->set_filterable( entity_name = 'Header'
                                  property    = 'Key' ).

        mpc_util->set_filter_single( entity_name = 'Header'
                                     property    = 'Key' ).

        mpc_util->set_required_filter( entity_name = 'Header'
                                       property    = 'Key' ).

        mpc_util->set_sortable( entity_name = 'Header'
                                property    = 'Key' ).

        mpc_util->set_updatable( entity_name = 'Header'
                                 property    = 'Key' ).

        " Labels - translatable
        mpc_util->set_label_from_text_element( text_symbol_owner = me
                                               entity_name       = 'Header'
                                               property          = 'Key'
                                               text_symbol       = '001' ).

        " WRONG - DO NOT COPY.
        " A literal label is not translatable (GW Rule 3.2).
*        mpc_util->set_label( entity_name = 'Header'
*                             property    = 'Key'
*                             label       = 'Key' ).

        " Dropdown
        mpc_util->set_drop_down_list( entity_name          = 'Header'
                                      entity_set_name      = 'StatusVHSet'
                                      property             = 'Status'
                                      description_property = 'Text' ).

        " Media
        mpc_util->set_media( entity_name        = 'Document'
                             mime_type_property = 'MimeType' ).

        " Function import
        mpc_util->set_applicable_path( function_import = 'GetPersonnelInformation'
                                       property        = 'IsReleasable' ).

        mpc_util->set_function_import_nullable( function_import = 'GetPersonnelInformation'
                                                parameter_name  = 'Id' ).

        " Tree table
        mpc_util->set_tree_table_properties( entity_name               = 'Header'
                                             node_id_property          = 'NodeId'
                                             level_property            = 'Level'
                                             parent_node_property      = 'ParentNodeId'
                                             drill_state_property      = 'DrillState'
                                             descendant_count_property = 'Magnitude' ).

      CATCH /iwbep/cx_mgw_med_exception INTO DATA(model_error).
        " One place to decide what a modelling error means for this
        " service. Failing visibly during development beats a service that
        " activates with silently incomplete metadata.
        ASSERT model_error IS NOT BOUND.
    ENDTRY.

  ENDMETHOD.
