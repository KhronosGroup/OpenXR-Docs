<sch:schema xmlns:sch="http://purl.oclc.org/dsdl/schematron"
            xmlns:sqf="http://www.schematron-quickfix.com/validator/process"
            queryBinding="xslt2">
    <!--
         Copyright (c) 2021-2026 The Khronos Group Inc.

         SPDX-License-Identifier: Apache-2.0
    -->

    <sch:pattern name="Vendor tag naming requirements">
        <sch:rule context="tags/tag">
            <!-- Our tooling treats a trailing X in a vendor tag as an experimental version, this will cause  -->
            <!-- problems if someone adds a vendor tag that ends in X. -->
            <!-- Please see gitlab merge request !2518 for more details. -->
            <sch:assert test="not(ends-with(@name, 'X'))">
                Vendor tag cannot end in "X" but got <sch:value-of select="@name" />
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Extension uniqueness and basic requirements">
        <!-- https://registry.khronos.org/OpenXR/specs/1.0/html/xrspec.html#extensions -->
        <sch:rule context="extensions/extension">
            <sch:assert id="extension_validity_and_uniqueness.name_required" test="@name">
                Extension <sch:value-of select="@number" /> must have a name
            </sch:assert>

            <sch:assert id="extension_validity_and_uniqueness.prefix" test="starts-with(@name, 'XR_')">
                Extension <sch:value-of select="@number" /> (<sch:value-of select="@name" />) must start with XR_
            </sch:assert>

            <sch:let name="vendor-tags" value="//tags/tag/@name"/>
            <sch:let name="extension-vendor-tag" value="@name/tokenize(., '_')[2]"/>
            <sch:let name="experimental-base-tag" value="replace($extension-vendor-tag, 'X[0-9]*$', '')"/>
            <sch:assert id="extension_validity_and_uniqueness.vendor_tag" test="($extension-vendor-tag = $vendor-tags) or ($experimental-base-tag = $vendor-tags)">
                Extension <sch:value-of select="@number" /> (<sch:value-of select="@name" />) must start with XR_ and vendor tag (but we got '<sch:value-of select="$extension-vendor-tag" />').
            </sch:assert>

            <sch:let name="extname" value="@name" />
            <sch:assert id="extension_validity_and_uniqueness.duplicate_name" test="not(preceding::extension[@name = $extname])">
                Extension <sch:value-of select="@number" />: duplicate name "<sch:value-of select="$extname"/>" (count = <sch:value-of select="count(//extensions/extension[@name = $extname])"/>)
            </sch:assert>

            <sch:let name="extnum" value="@number" />
            <sch:assert id="extension_validity_and_uniqueness.duplicate_number" test="not(preceding::extension[@number = $extnum])">
                <sch:value-of select="$extname"/> extension: duplicate number "<sch:value-of select="$extnum"/>" (count = <sch:value-of select="count(//extensions/extension[@number = $extnum])"/>)
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Use of vendor tag in naming">
        <!-- An element can only match one rule per pattern (first matching rule is used) -->
        <sch:rule id="exclusions" context="extensions/extension/require/command[@name='xrGetAudioOutputDeviceGuidOculus' or @name='xrGetAudioInputDeviceGuidOculus']"/>
        <sch:rule context="extensions/extension/require/type[@name]">
            <sch:let name="extension-vendor-tag" value="tokenize(../../@name, '_')[2]"/>
            <sch:assert test="ends-with(@name, $extension-vendor-tag)">
                Type name <sch:value-of select="@name"/> should end with the author ID (<sch:value-of select="$extension-vendor-tag"/> in the extension name).
            </sch:assert>
        </sch:rule>

        <sch:rule context="extensions/extension/require/enum[position() &gt; 2 and @name]">
            <sch:let name="extension-vendor-tag" value="tokenize(../../@name, '_')[2]"/>
            <sch:let name="alias" value="./@alias"/>
            <sch:assert test="ends-with(@name, $extension-vendor-tag) or ends-with($alias, $extension-vendor-tag)">
                Enumerant name <sch:value-of select="@name"/> should end with the author ID (<sch:value-of select="$extension-vendor-tag"/> in the extension name).
            </sch:assert>
        </sch:rule>

        <sch:rule context="extensions/extension/require/command[@name]">
            <sch:let name="extension-vendor-tag" value="tokenize(../../@name, '_')[2]"/>
            <sch:assert test="ends-with(@name, $extension-vendor-tag)">
                Function name <sch:value-of select="@name"/> should end with the author ID (<sch:value-of select="$extension-vendor-tag"/> in the extension name).
            </sch:assert>
        </sch:rule>

        <!-- Bitmask values live in a standalone <enums> block and are never listed
             in <require>, so the rules above never see them. Derive the author ID
             from the FlagBits type name instead of the extension name. -->
        <sch:rule id="naming.bitmask" context="enums[@type = 'bitmask']/enum[@name]">
            <sch:let name="vendor-tags" value="//tags/tag/@name"/>
            <sch:let name="bits-vendor-tag" value="replace(../@name, '^.*?([A-Z]+[0-9]*)$', '$1')"/>
            <sch:let name="experimental-base-tag" value="replace($bits-vendor-tag, 'X[0-9]*$', '')"/>
            <sch:let name="is-vendor-bitmask" value="$bits-vendor-tag = $vendor-tags or $experimental-base-tag = $vendor-tags"/>
            <sch:assert id="naming.bitmask.value" test="not($is-vendor-bitmask) or ends-with(@name, concat('_', $bits-vendor-tag))">
                Bitmask value <sch:value-of select="@name"/> should end with the author ID (<sch:value-of select="$bits-vendor-tag"/> in <sch:value-of select="../@name"/>).
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Extension basic requirements">
        <sch:rule id="extension-stub-fragment-exclusions-basic"
                  context="extensions/extension[@stubs='true' or @fragment='true']"/>
        <sch:rule context="extensions/extension[@name]">

            <sch:let name="extname" value="@name" />
            <sch:let name="specver_name" value="concat($extname, '_SPEC_VERSION')"/>
            <sch:let name="first_child_element" value="require/*[1]"/>
            <sch:let name="first_child_element_is_enum" value="require/*[1][name() = 'enum']"/>
            <sch:let name="first_child_element_named_spec_version" value="require/*[1][@name = $specver_name]"/>
            <sch:assert id="extension_validity_and_uniqueness.spec_version" test="$first_child_element_is_enum and $first_child_element_named_spec_version">
                <sch:value-of select="$extname"/> extension: First child element of 'require' should be a version enum named "<sch:value-of select="$specver_name"/>".
            </sch:assert>
            <sch:let name="second_child_element" value="require/*[2]"/>
            <sch:let name="extname_value" value="concat('&quot;', $extname, '&quot;')"/>
            <sch:let name="second_child_element_is_enum" value="require/*[2][name() = 'enum']"/>

            <sch:assert id="extension_validity_and_uniqueness.extension_name" test="if ($first_child_element_named_spec_version or count(require/*) &gt;= 2) then $second_child_element[name() = 'enum'] else true()">
                <sch:value-of select="$extname"/> extension: Second child element of 'require' should be a string enum (define) for the extension name.
            </sch:assert>
            <sch:assert id="extension_validity_and_uniqueness.extension_name_value" test="if ($second_child_element[name() = 'enum']) then $second_child_element[@value = $extname_value] else true()">
                <sch:value-of select="$extname"/> extension: Second child element of 'require' should be a name enum with value "<sch:value-of select="$extname_value"/>"  instead of "<sch:value-of select="$second_child_element/attribute::value"/>".
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Stub extension placeholders">
        <sch:rule context="extensions/extension[@stubs='true']">
            <sch:assert test="@name">
                Stub extension placeholder must have a name
            </sch:assert>
            <sch:assert test="@number">
                Stub extension placeholder <sch:value-of select="@name"/> must have a number
            </sch:assert>
            <sch:assert test="@type">
                Stub extension placeholder <sch:value-of select="@name"/> must have a type
            </sch:assert>
            <sch:assert test="not(@fragment='true')">
                Stub extension placeholder <sch:value-of select="@name"/> cannot also have fragment='true'
            </sch:assert>
            <sch:assert test="not(@supported='openxr')">
                Stub extension placeholder <sch:value-of select="@name"/> cannot be supported='openxr'
            </sch:assert>
            <sch:assert test="not(*)">
                Stub extension placeholder <sch:value-of select="@name"/> must not have child elements
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Active extension basic requirements">
        <!-- capitalization for "reserved" extension number name enums is often wrong, so just going to exclude those from this assert. -->
        <sch:rule context="extensions/extension[@supported = 'openxr']">
            <sch:let name="extname" value="@name" />
            <sch:let name="extname_name" value="concat(upper-case($extname), '_EXTENSION_NAME')"/>
            <sch:let name="second_child_element" value="require/*[2]"/>
            <sch:assert id="extension_validity_and_uniqueness.extension_name_identifier" test="if ($second_child_element[name() = 'enum']) then $second_child_element[attribute::name = $extname_name] else true()" >
                <sch:value-of select="$extname"/> extension: Second child element of enabled extension's 'require' should be a name enum with name "<sch:value-of select="$extname_name"/>" instead of "<sch:value-of select="$second_child_element/attribute::name"/>"
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="KHR must be ratified">
        <!-- Verify that any KHR extensions have the ratified="openxr" attribute. -->
        <sch:rule context="extensions/extension[@supported = 'openxr' and starts-with(@name, 'XR_KHR_')]">
            <sch:let name="is_ratified" value="@ratified = 'openxr'"/>
            <sch:assert id="khr.ratified" test="$is_ratified" >
                <sch:value-of select="@name"/> KHR extension must be ratified.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Experimental extensions must be provisional">
        <!-- Verify that any experimental extensions have the provisional="true" attribute. -->
        <sch:rule context="extensions/extension[@supported = 'openxr' and matches(tokenize(@name, '_')[2], 'X[0-9]*$')]">
            <sch:let name="is_provisional" value="@provisional = 'true'"/>
            <sch:assert test="$is_provisional">
                <sch:value-of select="@name"/> experimental extension must be provisional.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Non-experimental extensions must not be provisional">
        <!-- Verify that non-experimental extensions do not have the provisional="true" attribute. -->
        <sch:rule context="extensions/extension[@provisional = 'true']">
            <sch:let name="is_experimental" value="matches(tokenize(@name, '_')[2], 'X[0-9]*$')"/>
            <sch:assert test="$is_experimental">
                <sch:value-of select="@name"/> non-experimental extension must not be marked as provisional.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Extensions extend valid enums">
        <sch:rule context="extensions/extension/require/enum[@extends]">
            <sch:let name="attr_val" value="current()/@extends"/>
            <sch:assert test="/registry/enums[@name=$attr_val]">
                <sch:value-of select="current()/../../name()"/>: <sch:value-of select="current()/@name"/> cannot extend enum <sch:value-of select="$attr_val"/> which does not exist.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Dependency features/extensions must exist -->
    <sch:pattern abstract="true" id="depends_base">
        <!-- Context is the tag with the depends= attribute -->
        <sch:rule context="$contextElement">
            <sch:let name="deps" value="tokenize(current()/@depends, '[,+()]\s*')"/>
            <sch:let name="feature_names" value="//feature/@name"/>
            <sch:let name="extensions" value="//extensions/extension/@name"/>

            <sch:assert test="every $id in $deps satisfies $id = $feature_names or $id = $extensions">
                <sch:value-of select="$queryType"/>: <sch:value-of select="$queryDesc"/> mentions an unknown feature in a dependency: <sch:value-of select="$deps"/>
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern is-a="depends_base">
        <sch:param name="contextElement" value="feature/require[@depends]"/>
        <sch:param name="queryType" value="current()/../@name"/>
        <sch:param name="queryDesc" value="'require within feature'"/>
    </sch:pattern>

    <sch:pattern is-a="depends_base">
        <sch:param name="contextElement" value="extensions/extension[@depends]"/>
        <sch:param name="queryType" value="current()/@name"/>
        <sch:param name="queryDesc" value="'extension'"/>
    </sch:pattern>

    <sch:pattern is-a="depends_base">
        <sch:param name="contextElement" value="extensions/extension/require[@depends]"/>
        <sch:param name="queryType" value="current()/../@name"/>
        <sch:param name="queryDesc" value="'require within extension'"/>
    </sch:pattern>

    <sch:pattern abstract="true" id="defined_types_base">
        <!-- Context is the function, etc  -->
        <sch:rule context="$entityElement">
            <sch:assert test="//types/type[@name = $queryType] or //types/type/name/text() = $queryType">
                <sch:value-of select="$entityElement"/>: <sch:value-of select="$queryDesc"/> uses an unknown type: <sch:value-of select="$queryType"/>
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Function return types must exist -->
    <sch:pattern is-a="defined_types_base">
        <sch:param name="entityElement" value="commands/command[param]"/>
        <sch:param name="queryType" value="current()/proto/type/text()"/>
        <sch:param name="queryDesc" value="'Return value'"/>
    </sch:pattern>

    <!-- bitvalues types must exist -->
    <sch:pattern is-a="defined_types_base">
        <sch:param name="entityElement" value="types/type[@bitvalues]"/>
        <sch:param name="queryType" value="current()/@bitvalues"/>
        <sch:param name="queryDesc" value="'bitvalues attribute'"/>
    </sch:pattern>


    <!-- Member/parameter types must exist -->
    <sch:pattern abstract="true" id="defined_types">
        <!-- Context is the struct member or function parameter with a type -->
        <sch:rule context="$contextElement">
            <sch:let name="struct_name" value="current()/../@name"/>
            <sch:let name="mp_name" value="current()/name/text()"/>
            <sch:let name="mp_type" value="current()/type/text()"/>
            <sch:assert test="//types/type[@name = $mp_type] or //types/type/name/text() = $mp_type">
                <sch:value-of select="$struct_or_func_name"/>: Parameter/field '<sch:value-of select="$mp_name"/>' uses an unknown type: <sch:value-of select="$mp_type"/>
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Parameter types must exist -->
    <sch:pattern is-a="defined_types">
        <sch:param name="contextElement" value="commands/command/param"/>
        <sch:param name="struct_or_func_name" value="current()/../proto/name/text()"/>
    </sch:pattern>

    <!-- Member types must exist -->
    <sch:pattern is-a="defined_types">
        <sch:param name="contextElement" value="types/type[@category = ('struct', 'union')]/member"/>
        <sch:param name="struct_or_func_name" value="current()/@name"/>
    </sch:pattern>

    <!--
         Type reference extension ordering: extensions are emitted in number
         order in the combined header, so if extension B uses a type defined
         by extension A, then A must have a lower (or equal) extension number.
         Otherwise the type is used before it is declared.
         See: https://gitlab.khronos.org/openxr/openxr/-/issues/2054
    -->

    <!-- Struct member types must come from same or lower-numbered extensions -->
    <sch:pattern name="Struct member type reference extension ordering">
        <sch:rule context="types/type[@category = ('struct', 'union')]/member/type">
            <sch:let name="struct_name" value="ancestor::type/@name"/>
            <sch:let name="ref_type" value="text()"/>

            <!-- Extension that introduces the struct containing this member -->
            <sch:let name="struct_ext"
                     value="//extensions/extension[require/type[@name = $struct_name]]"/>
            <!-- Extension that introduces the referenced type -->
            <sch:let name="ref_ext"
                     value="//extensions/extension[require/type[@name = $ref_type]]"/>

            <!-- Normalize experimental suffix for same-base-extension check (e.g. FOOX1 -> FOO) -->
            <sch:let name="struct_ext_base"
                     value="replace($struct_ext/@name, 'XR_([A-Z]+)X[0-9]*_', 'XR_$1_')"/>
            <sch:let name="ref_ext_base"
                     value="replace($ref_ext/@name, 'XR_([A-Z]+)X[0-9]*_', 'XR_$1_')"/>

            <!-- Pre-existing extension pairs where the referenced type has a higher number.
                 These cannot be fixed because extension numbers are immutable. -->
            <sch:let name="is_exception" value="
                concat($struct_ext/@name, ':', $ref_ext/@name) = (
                    'XR_EXT_performance_settings:XR_EXT_thermal_query',
                    'XR_FB_scene:XR_EXT_uuid',
                    'XR_FB_spatial_entity:XR_EXT_uuid',
                    'XR_FB_spatial_entity_container:XR_EXT_uuid',
                    'XR_FB_spatial_entity_query:XR_EXT_uuid',
                    'XR_FB_spatial_entity_query:XR_FB_spatial_entity_storage',
                    'XR_FB_spatial_entity_sharing:XR_FB_spatial_entity_user',
                    'XR_FB_spatial_entity_storage:XR_EXT_uuid',
                    'XR_META_headset_id:XR_EXT_uuid',
                    'XR_META_spatial_entity_discovery:XR_EXT_uuid',
                    'XR_META_spatial_entity_persistence:XR_EXT_uuid',
                    'XR_ML_localization_map:XR_EXT_uuid',
                    'XR_ML_spatial_anchors_storage:XR_EXT_uuid'
                )
            "/>

            <sch:assert id="type_ref_ordering.higher_number" test="
                not($struct_ext) or not($ref_ext)
                or $struct_ext/@name = $ref_ext/@name
                or $struct_ext_base = $ref_ext_base
                or number($ref_ext/@number) &lt;= number($struct_ext/@number)
                or $is_exception
            ">
                <sch:value-of select="$struct_name"/>: member type <sch:value-of select="$ref_type"/> is defined in <sch:value-of select="$ref_ext/@name"/> (number <sch:value-of select="$ref_ext/@number"/>), which has a higher extension number than <sch:value-of select="$struct_ext/@name"/> (number <sch:value-of select="$struct_ext/@number"/>). The referenced type must come from a lower-numbered extension to avoid use-before-declaration in the combined header.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Command parameter types must come from same or lower-numbered extensions -->
    <sch:pattern name="Command parameter type reference extension ordering">
        <sch:rule context="commands/command/param/type">
            <sch:let name="cmd_name" value="ancestor::command/proto/name/text()"/>
            <sch:let name="ref_type" value="text()"/>

            <sch:let name="cmd_ext"
                     value="//extensions/extension[require/command[@name = $cmd_name]]"/>
            <sch:let name="ref_ext"
                     value="//extensions/extension[require/type[@name = $ref_type]]"/>

            <sch:let name="cmd_ext_base"
                     value="replace($cmd_ext/@name, 'XR_([A-Z]+)X[0-9]*_', 'XR_$1_')"/>
            <sch:let name="ref_ext_base"
                     value="replace($ref_ext/@name, 'XR_([A-Z]+)X[0-9]*_', 'XR_$1_')"/>

            <!-- Pre-existing extension pairs where the referenced type has a higher number.
                 These cannot be fixed because extension numbers are immutable. -->
            <sch:let name="is_exception" value="
                concat($cmd_ext/@name, ':', $ref_ext/@name) = (
                    'XR_BD_spatial_anchor:XR_EXT_future',
                    'XR_BD_spatial_anchor_sharing:XR_EXT_future',
                    'XR_BD_spatial_scene:XR_EXT_future',
                    'XR_BD_spatial_sensing:XR_EXT_future',
                    'XR_EXT_performance_settings:XR_EXT_thermal_query',
                    'XR_FB_spatial_entity:XR_EXT_uuid',
                    'XR_ML_localization_map:XR_EXT_uuid',
                    'XR_ML_spatial_anchors:XR_EXT_future',
                    'XR_ML_spatial_anchors_storage:XR_EXT_future'
                )
            "/>

            <sch:assert id="type_ref_ordering.command_param" test="
                not($cmd_ext) or not($ref_ext)
                or $cmd_ext/@name = $ref_ext/@name
                or $cmd_ext_base = $ref_ext_base
                or number($ref_ext/@number) &lt;= number($cmd_ext/@number)
                or $is_exception
            ">
                <sch:value-of select="$cmd_name"/>: parameter type <sch:value-of select="$ref_type"/> is defined in <sch:value-of select="$ref_ext/@name"/> (number <sch:value-of select="$ref_ext/@number"/>), which has a higher extension number than <sch:value-of select="$cmd_ext/@name"/> (number <sch:value-of select="$cmd_ext/@number"/>). The referenced type must come from a lower-numbered extension to avoid use-before-declaration in the combined header.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- structextends targets must come from same or lower-numbered extensions -->
    <sch:pattern name="structextends type reference extension ordering">
        <sch:rule context="types/type[@category = 'struct' and @structextends]">
            <sch:let name="struct_name" value="@name"/>
            <sch:let name="extended_names" value="tokenize(@structextends, ',')"/>

            <sch:let name="struct_ext"
                     value="//extensions/extension[require/type[@name = $struct_name]]"/>
            <sch:let name="struct_ext_base"
                     value="replace($struct_ext/@name, 'XR_([A-Z]+)X[0-9]*_', 'XR_$1_')"/>

            <!-- Pre-existing extension pairs where the referenced type has a higher number.
                 These cannot be fixed because extension numbers are immutable.
                 XR_FB_spatial_entity_query:XR_META_spatial_entity_group_sharing lets
                 XrSpaceUuidFilterInfoFB and XrSpaceGroupUuidFilterInfoMETA be chained in
                 either order; structextends only adds a comment to the header. -->
            <sch:let name="is_exception" value="
                $struct_ext/@name and (
                    some $ext_name in $extended_names satisfies
                        concat($struct_ext/@name, ':', //extensions/extension[require/type[@name = $ext_name]]/@name) = (
                            'XR_BD_future_progress:XR_EXT_future',
                            'XR_FB_spatial_entity_query:XR_META_spatial_entity_group_sharing'
                        )
                )
            "/>

            <sch:assert id="type_ref_ordering.structextends" test="
                not($struct_ext)
                or $is_exception
                or (every $ext_name in $extended_names satisfies (
                    let $ext_ext := //extensions/extension[require/type[@name = $ext_name]]
                    return not($ext_ext)
                        or $struct_ext/@name = $ext_ext/@name
                        or replace($ext_ext/@name, 'XR_([A-Z]+)X[0-9]*_', 'XR_$1_') = $struct_ext_base
                        or number($ext_ext/@number) &lt;= number($struct_ext/@number)
                ))
            ">
                <sch:value-of select="$struct_name"/>: structextends <sch:value-of select="@structextends"/> but one of those types comes from a higher-numbered extension. The extended type must come from a lower-numbered extension to avoid use-before-declaration in the combined header.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- look for structs with structextends -->
    <sch:pattern name="structextends">
        <sch:rule context="types/type[@structextends]">
            <sch:let name="structextends_names" value="current()/@structextends/tokenize(., ',')"/>
            <!-- the thing you extend must exist -->
            <sch:assert test="every $struct in $structextends_names satisfies /registry/types/type[@name=$struct]">
                <sch:value-of select="current()/@name"/> structextends: names <sch:value-of select="string-join($structextends_names, ', ')"/> but one of those types does not exist.
            </sch:assert>

            <sch:let name="structextends" value="/registry/types/type[@name=$structextends_names]"/>
            <!-- TODO this is an exception because we want to make sure the location array is populated, but the rest is returnedonly. -->
            <sch:let name="is_returnedonly_exception" value="$structextends/@name = ('XrHandJointLocationsEXT')"/>
            <!-- you probably want to agree on presence/absence of "returnedonly" with the struct you extend -->
            <sch:assert test="every $extend_type in $structextends satisfies count($extend_type/@returnedonly) = count(current()/@returnedonly) or $is_returnedonly_exception" role="warning">
                <sch:value-of select="current()/@name"/> structextends warning: This struct and one of the structs it extends, <sch:value-of select="$structextends_names"/>, do not agree on whether they are "returnedonly".
                    <sch:value-of select="current()/@name"/> says returnedonly=<sch:value-of select="count(current()/@returnedonly)"/>
                    This is not an always an error, but usually is.
            </sch:assert>
            <!-- can't extend a struct without a next pointer -->
            <sch:assert test="every $extend_type in $structextends satisfies $extend_type/member/name[text()='next']">
                <sch:value-of select="current()/@name"/> structextends: cannot extend <sch:value-of select="$structextends_names"/>, as one of these types does not have a next pointer.
            </sch:assert>

            <sch:let name="extended_base_headers" value="$structextends_names[contains(., 'BaseHeader')]"/>
            <!-- TODO: these should use parentstruct instead of structextends -->
            <sch:let name="is_base_header_without_children_exception" value="current()/@name = (
                'XrSpatialEntityComponentDataLocationBD',
                'XrSpatialEntityComponentDataSemanticBD',
                'XrSpatialEntityComponentDataBoundingBox2DBD',
                'XrSpatialEntityComponentDataPolygonBD',
                'XrSpatialEntityComponentDataBoundingBox3DBD',
                'XrSpatialEntityComponentDataTriangleMeshBD',
                'XrSpatialEntityComponentDataSphereBD',
                'XrSpatialEntityComponentDataLightEstimationBD',
                'XrSpatialEntityComponentDataPlaneOrientationBD',
                'XrSpatialEntityComponentDataDynamicObjectBD'
            )"/>
            <!-- a BaseHeader with no children cannot be passed anywhere, so there is nothing to chain to -->
            <sch:assert id="struct.structextends.base_header_without_children" test="$is_base_header_without_children_exception or (every $base in $extended_base_headers satisfies /registry/types/type[@parentstruct = $base])">
                <sch:value-of select="current()/@name"/> structextends: extends <sch:value-of select="string-join($extended_base_headers, ', ')"/>, but no struct has that as its parentstruct. If <sch:value-of select="current()/@name"/> is passed in place of the base header, use parentstruct instead of structextends.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- look for structs with parentstruct -->
    <sch:pattern name="parentstruct">
        <sch:rule context="types/type[@parentstruct]">
            <sch:let name="parentstruct_name" value="current()/@parentstruct"/>
            <!-- the parent struct must exist -->
            <sch:assert test="/registry/types/type[@name=$parentstruct_name]">
                <sch:value-of select="current()/@name"/> parentstruct: names <sch:value-of select="$parentstruct_name"/> as parent struct but that type does not exist.  Did you specify the wrong parent type name?
            </sch:assert>

            <sch:assert test="contains($parentstruct_name, 'BaseHeader')">
                <sch:value-of select="current()/@name"/> parentstruct: names <sch:value-of select="$parentstruct_name"/> as parent struct but that type name does not include "BaseHeader".  Did you specify the wrong parent type name?
            </sch:assert>

            <sch:let name="parentstruct" value="/registry/types/type[@name=$parentstruct_name]"/>

            <!-- parentstruct must have type and next -->
            <sch:assert test="$parentstruct/member/name[text()='type']">
                <sch:value-of select="current()/@name"/> parentstruct: names <sch:value-of select="$parentstruct_name"/> as parent, but <sch:value-of select="$parentstruct_name"/> cannot be a parent struct type, as it has no type field. Did you specify the wrong parent type name?
            </sch:assert>
            <sch:assert test="$parentstruct/member/name[text()='next']">
                <sch:value-of select="current()/@name"/> parentstruct: names <sch:value-of select="$parentstruct_name"/> as parent, but <sch:value-of select="$parentstruct_name"/> cannot be a parent struct type, as it has no next pointer. Did you specify the wrong parent type name?
            </sch:assert>

            <!-- parentstruct must not have a value for its type -->
            <sch:assert test="count($parentstruct/member/name[text()='next']/@value) = 0">
                <sch:value-of select="$parentstruct_name"/>: cannot be a parent struct type, as it has a value attribute for its type field. (indicated as the parent of <sch:value-of select="current()/@name"/>)
            </sch:assert>

            <!-- you must agree on presence/absence of "returnedonly" with the parent struct -->
            <!-- TODO fix exceptions -->
            <sch:let name="is_exception" value="current()/@name = (
                'XrEventDataPerfSettingsEXT',
                'XrEventDataMainSessionVisibilityChangedEXTX',
                'XrEventDataViveTrackerConnectedHTCX'
            )"/>
            <sch:assert test="count($parentstruct/@returnedonly) = count(current()/@returnedonly) or $is_exception">
                <sch:value-of select="current()/@name"/>: parent returnedonly mismatch: The struct and its parent struct, <sch:value-of select="$parentstruct_name"/>, do not agree on whether they are "returnedonly".
                    <sch:value-of select="current()/@name"/> says <sch:value-of select="count(current()/@returnedonly)"/>,
                    but <sch:value-of select="$parentstruct_name"/> says <sch:value-of select="count($parentstruct/@returnedonly)"/>
                    Either both should have them, or neither should.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Make sure structs with a parent struct share their initial members. -->
    <sch:pattern>
        <sch:rule context="types/type[@parentstruct]/member">

            <sch:let name="struct_name" value="current()/ancestor::type/@name"/>
            <sch:let name="parentstruct_name" value="current()/ancestor::type/@parentstruct"/>
            <sch:let name="parentstruct" value="/registry/types/type[@name=$parentstruct_name]"/>
            <sch:let name="parent_member_count" value="count($parentstruct/member)" />
            <sch:let name="field_num" value="count(current()/preceding-sibling::member) + 1" />
            <sch:let name="field_name" value="current()/name/text()"/>
            <sch:let name="should_be_shared_with_parent" value="not($field_num > $parent_member_count)"/>
            <sch:let name="matching_parent_field" value="$parentstruct/member[position() = $field_num]" />
            <sch:let name="matching_parent_field_name" value="$matching_parent_field/name/text()" />
            <sch:let name="is_exception" value="$struct_name = 'XrCompositionLayerPassthroughFB' and $field_name = 'flags'"/>

            <sch:assert test="$field_name = $matching_parent_field_name or not($should_be_shared_with_parent) or $is_exception">
                <sch:value-of select="$struct_name"/>: field <sch:value-of select="$field_name"/> (field number <sch:value-of select="$field_num"/>) should have matching name to the corresponding parent field, but does not: <sch:value-of select="$matching_parent_field_name"/>. Please make them match.
            </sch:assert>

            <sch:let name="field_text" value="normalize-space(string-join(current()/text(), ' '))"/>
            <sch:let name="matching_parent_field_text" value="normalize-space(string-join($matching_parent_field/text(), ' '))" />
            <sch:assert test="$field_text = $matching_parent_field_text or not($should_be_shared_with_parent)">
                <sch:value-of select="$struct_name"/>: field <sch:value-of select="$field_name"/> (field number <sch:value-of select="$field_num"/>) should have matching text contents (type, modifiers, and name) to the corresponding parent field (<sch:value-of select="$matching_parent_field_name"/>) after normalizing spaces, but it does not: "<sch:value-of select="$field_text"/>" != "<sch:value-of select="$matching_parent_field_text"/>". Please make them match.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Structs with next member that don't appear in functions or other structs must have parentstruct or structextends -->
    <sch:pattern name="Structs with next member validation">
        <sch:rule context="types/type[@category='struct' and member/name/text()='next']">
            <sch:let name="struct_name" value="current()/@name"/>

            <!-- Check if this struct appears as a parameter type in any command -->
            <sch:let name="appears_in_function" value="//commands/command/param/type[text() = $struct_name]"/>

            <!-- Check if this struct appears as a member type in any other struct -->
            <sch:let name="appears_in_struct" value="//types/type[@category='struct']/member/type[text() = $struct_name]"/>

            <!-- Check if struct has parentstruct or structextends -->
            <sch:let name="has_parentstruct" value="count(current()/@parentstruct) > 0"/>
            <sch:let name="has_structextends" value="count(current()/@structextends) > 0"/>

            <!-- Exception for BaseHeader structs - they are base types used polymorphically -->
            <sch:let name="is_base_header" value="contains($struct_name, 'BaseHeader')"/>

            <!-- TODO: Temporary exceptions - these should be fixed to have proper parentstruct/structextends -->
            <sch:let name="is_temporary_exception" value="$struct_name = (
                'XrDevicePcmSampleRateStateFB',
                'XrSpatialContainerInfoEXT',
                'XrTrackableImageConfigurationANDROID'
            )"/>

            <!-- If struct does not appear in any function or other struct and has neither parentstruct nor structextends, raise error -->
            <sch:assert id="struct.next.missing_attributes" test="$appears_in_function or $appears_in_struct or $has_parentstruct or $has_structextends or $is_base_header or $is_temporary_exception">
                <sch:value-of select="$struct_name"/>: Struct has a 'next' member but does not appear as a parameter to any function or as a member in another struct, and is missing both 'parentstruct' and 'structextends' attributes. Structs with 'next' members that are not used as function parameters or struct members should have at least one of these attributes to indicate their role in the type hierarchy.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- some naming convention enforcement -->
    <sch:pattern name="common name types">
        <!-- Xr...Info types -->
        <sch:rule context="types/type[@category = 'struct' and ./member/name/text() = 'next' and contains(@name, 'Info') and starts-with(@name, 'Xr')]">
            <sch:assert test="count(current()/@returnedonly) = 0">
                <sch:value-of select="current()/@name"/>: Named as Xr...Info (an input struct), but it's marked as returnedonly (an output). Rename if this is an output struct, remove returnedonly if it is an input struct.
            </sch:assert>

            <!-- TODO fix the exceptions we can -->
            <sch:let name="is_exception" value="current()/@name = (
                'XrApiLayerNextInfo',
                'XrFoveationProfileCreateInfoFB',
                'XrSwapchainCreateInfoFoveationFB',
                'XrFoveationLevelProfileCreateInfoFB',
                'XrRenderModelPathInfoFB',
                'XrRenderModelLoadInfoFB',
                'XrKeyboardSpaceCreateInfoFB'
            )"/>
            <sch:assert test="current()/member[name/text() = 'next']/text() = 'const ' or $is_exception">
                <sch:value-of select="current()/@name"/>: All Xr...Info are input structs, so next must be pointer to const. (If you do not want this to be an input struct, try using Xr...State for outputs that change during runtime, or Xr...Properties for outputs that do not)
            </sch:assert>
        </sch:rule>

        <!-- Xr...State types -->
        <sch:rule context="types/type[@category = 'struct' and ./member/name/text() = 'next' and contains(@name, 'State') and starts-with(@name, 'Xr')]">
            <!-- Event data structs must match XrEventDataBaseHeader, which has a const next pointer -->
            <sch:let name="event_data" value="current()/@parentstruct = 'XrEventDataBaseHeader'"/>
            <!-- TODO fix the exceptions we can -->
            <sch:let name="is_exception" value="current()/@name = (
                'XrPerformanceMetricsStateMETA',
                'XrSpatialFilterTrackingStateEXT'
            )"/>
            <sch:assert test="not(current()/member[name/text() = 'next']/text() = 'const ') or $is_exception or $event_data">
                <sch:value-of select="current()/@name"/>: All Xr...State are output structs, so next must be pointer to non-const. Fix the const-ness, or rename if this is not supposed to be an output struct.
            </sch:assert>
        </sch:rule>

        <!-- Xr...Properties types -->
        <sch:rule context="types/type[@category = 'struct' and ./member/name/text() = 'next' and contains(@name, 'Properties') and starts-with(@name, 'Xr')]">
            <!-- TODO fix the exceptions we can -->
            <sch:let name="is_exception" value="current()/@name = (
                'XrSystemSpatialEntityPropertiesFB',
                'XrSystemPassthroughPropertiesFB',
                'XrSystemPassthroughProperties2FB',
                'XrSystemSpacePersistencePropertiesMETA',
                'XrSystemSpaceDiscoveryPropertiesMETA',
                'XrSystemPassthroughColorLutPropertiesMETA',
                'XrSystemTrackablesPropertiesANDROID'
            )"/>
            <sch:assert test="not(current()/member[name/text() = 'next']/text() = 'const ') or $is_exception">
                <sch:value-of select="current()/@name"/>: All Xr....Properties are (at least) output structs, so next must be pointer to non-const. Fix the const-ness, or rename if this is not supposed to be an output struct.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Naming of SystemProperties types -->
    <sch:pattern>
        <sch:rule context="types/type[@category = 'struct' and @structextends = 'XrSystemProperties']">
            <sch:let name="is_exception" value="current()/@name = 'XrRenderModelCapabilitiesRequestFB'" />
            <sch:assert test="starts-with(@name, 'XrSystem') or $is_exception">
                <sch:value-of select="current()/@name"/>: Extends XrSystemProperties, but the name doesn't start with XrSystem. Should be named XrSystem...PropertiesAUTHOR.
            </sch:assert>
            <sch:assert test="contains(@name, 'Properties') or $is_exception">
                <sch:value-of select="current()/@name"/>: Extends XrSystemProperties, but the name doesn't include Properties. Should be named XrSystem...PropertiesAUTHOR.
            </sch:assert>
        </sch:rule>

        <sch:rule context="types/type[@category = 'struct' and starts-with(@name, 'XrSystem') and contains(@name, 'Properties')]">
            <sch:assert test="current()/@structextends = 'XrSystemProperties' or current()/@name = ('XrSystemProperties', 'XrSystemGraphicsProperties', 'XrSystemTrackingProperties')">
                <sch:value-of select="current()/@name"/>: Looks like XrSystem...PropertiesAUTHOR, but missing structextends=XrSystemProperties: Add that, or rename.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Naming of event data types -->
    <sch:pattern>
        <sch:rule context="types/type[@category = 'struct' and @structextends = 'XrEventDataBaseHeader']">
            <sch:assert test="starts-with(@name, 'XrEventData')">
                <sch:value-of select="current()/@name"/>: Extends XrEventDataBaseHeader, but the name doesn't start with XrEventData. Should be named XrEventData...AUTHOR.
            </sch:assert>
        </sch:rule>

        <sch:rule context="types/type[@category = 'struct' and starts-with(@name, 'XrEventData')]">
            <sch:assert test="current()/@parentstruct = 'XrEventDataBaseHeader' or current()/@name = ('XrEventDataBaseHeader', 'XrEventDataBuffer')">
                <sch:value-of select="current()/@name"/>: Looks like XrEventData...AUTHOR, but missing parentstruct=XrEventDataBaseHeader: Add that, or rename.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Naming of composition layer types -->
    <sch:pattern>
        <sch:rule context="types/type[@category = 'struct' and starts-with(@name, 'XrCompositionLayer')]">
            <!-- Previously we have used the `XrCompositionLayer` prefix for structextends and parentstruct XrCompositionLayerBaseHeader -->
            <!-- This type of usage leads to confusion and should be discouraged in future -->
            <sch:let name="is_exception" value="current()/@name = (
                'XrCompositionLayerBaseHeader',
                'XrCompositionLayerDepthInfoKHR',
                'XrCompositionLayerProjectionView',
                'XrCompositionLayerImageLayoutFB',
                'XrCompositionLayerAlphaBlendFB',
                'XrCompositionLayerSecureContentFB',
                'XrCompositionLayerColorScaleBiasKHR',
                'XrCompositionLayerDepthTestVARJO',
                'XrCompositionLayerReprojectionInfoMSFT',
                'XrCompositionLayerReprojectionPlaneOverrideMSFT',
                'XrCompositionLayerSpaceWarpInfoFB',
                'XrCompositionLayerSettingsFB',
                'XrCompositionLayerDepthTestFB'
            )"/>
            <sch:assert id="struct.compositionlayer.wrongpolymorphism" test="@parentstruct = 'XrCompositionLayerBaseHeader' or $is_exception">
                <sch:value-of select="current()/@name"/>: Looks like XrCompositionLayer...AUTHOR, but missing parentstruct=XrCompositionLayerBaseHeader: Add that, or rename.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- XR_EXT_future struct naming -->
    <sch:pattern>
        <sch:rule context="types/type[@category = 'struct' and @parentstruct = 'XrFutureCompletionBaseHeaderEXT']">
            <sch:assert test="matches(current()/@name, 'Completion([A-Z]+(X[1-9])?)?$')">
                <sch:value-of select="current()/@name"/> name should contain Completion at the end because it is a XrFutureEXT Completion, for example XrFooCreateCompletionEXT.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- XR_EXT_future command naming -->
    <sch:pattern>
        <sch:rule context="command[param/type/text()='XrFutureEXT']">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:let name="is_exception" value="$command_name = ('xrPollFutureEXT', 'xrCancelFutureEXT')"/>

            <sch:assert test="matches($command_name, '^xr([A-Z][a-z]+)+(Async|Complete)([A-Z]+(X[1-9])?)?$') or $is_exception">
                <sch:value-of select="$command_name"/> has a XrFutureEXT parameter. Its name must contain Async or Complete at the end, for example xrCreateFooAsyncEXT.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- XR_EXT_future Async command parameter requirements -->
    <sch:pattern>
        <sch:rule context="command[param/type/text()='XrFutureEXT' and contains(proto/name/text(),'Async')]">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:let name="is_exception" value="$command_name = ('xrPollFutureEXT', 'xrCancelFutureEXT')"/>
            <sch:let name="last_param" value="current()/param[last()]/type/text()"/>
            <sch:let name="last_param_name" value="current()/param[last()]/name/text()"/>

            <sch:assert test="$last_param = 'XrFutureEXT' or $is_exception">
                <sch:value-of select="$command_name"/>: XrFutureEXT must be the last parameter.
            </sch:assert>

            <sch:assert test="$last_param_name = 'future' or $is_exception">
                <sch:value-of select="$command_name"/>: The XrFutureEXT parameter must be named 'future' not '<sch:value-of select="$last_param_name"/>'.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- XR_EXT_future Complete command parameter requirements -->
    <sch:pattern>
        <sch:rule context="command[param/type/text()='XrFutureEXT' and contains(proto/name/text(),'Complete')]">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:let name="is_exception" value="$command_name = ('xrPollFutureEXT', 'xrCancelFutureEXT')"/>
            <sch:let name="one_to_last_param" value="current()/param[last()-1]/type/text()"/>
            <sch:let name="one_to_last_param_name" value="current()/param[last()-1]/name/text()"/>
            <sch:let name="last_param" value="current()/param[last()]/type/text()"/>
            <sch:let name="last_param_name" value="current()/param[last()]/name/text()"/>
            <sch:let name="last_param_parent_type" value="//types/type[@name = $last_param]/@parentstruct"/>
            <sch:let name="errorcodes" value="current()/@errorcodes"/>

            <sch:assert test="$one_to_last_param = 'XrFutureEXT' or $is_exception">
                <sch:value-of select="$command_name"/> XrFutureEXT must be the second to last parameter.
            </sch:assert>

            <sch:assert test="$one_to_last_param_name = 'future' or $is_exception">
                <sch:value-of select="$command_name"/>: The XrFutureEXT parameter must be named 'future' not '<sch:value-of select="$one_to_last_param_name"/>'.
            </sch:assert>

            <sch:assert test="matches($last_param, 'Completion([A-Z]+(X[1-9])?)?$') or $is_exception">
                <sch:value-of select="$command_name"/>'s last parameter type name must end with 'Completion' or 'CompletionVENDOR', currently it is <sch:value-of select="$last_param"/>
            </sch:assert>

            <sch:assert test="$last_param_parent_type = 'XrFutureCompletionBaseHeaderEXT' or $is_exception">
                <sch:value-of select="$command_name"/>'s last parameter (<sch:value-of select="$last_param"/>) must have its parentstruct set to XrFutureCompletionBaseHeaderEXT, current value = <sch:value-of select="$last_param_parent_type"/>
            </sch:assert>

            <sch:assert test="$last_param_name = 'completion' or $is_exception">
                <sch:value-of select="$command_name"/>'s last parameter (<sch:value-of select="$last_param"/>) must be named 'completion' not '<sch:value-of select="$last_param_name"/>'.
            </sch:assert>

            <sch:assert test="contains($errorcodes, 'XR_ERROR_FUTURE_PENDING_EXT') or $is_exception">
                <sch:value-of select="$command_name"/>'s errorcodes must contain XR_ERROR_FUTURE_PENDING_EXT.
            </sch:assert>

            <sch:assert test="contains($errorcodes, 'XR_ERROR_FUTURE_INVALID_EXT') or $is_exception">
                <sch:value-of select="$command_name"/>'s errorcodes must contain XR_ERROR_FUTURE_INVALID_EXT.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern>
        <!-- Things with a parent struct -->
        <sch:rule context="types/type[@parentstruct]">
            <sch:let name="parentstruct_name" value="current()/@parentstruct" />
            <sch:let name="is_spacefilterinfo" value="$parentstruct_name = 'XrSpaceFilterInfoBaseHeaderFB'"/>
            <sch:let name="is_future_completion" value="$parentstruct_name = 'XrFutureCompletionBaseHeaderEXT'"/>
            <sch:let name="expected_prefix" value="if ($is_spacefilterinfo) then 'XrSpace' else substring-before($parentstruct_name, 'BaseHeader')"/>

            <!-- TODO fix exception with alias? -->
            <sch:let name="is_exception" value="current()/@name = ('XrInteractionProfileDpadBindingEXT', 'XrInteractionProfileAnalogThresholdVALVE')"/>
            <sch:assert test="starts-with(current()/@name, $expected_prefix) or $is_exception or $is_future_completion">
                <sch:value-of select="current()/@name"/>: Name should start with <sch:value-of select="$expected_prefix" /> because its parent struct type is <sch:value-of select="current()/@parentstruct" />.
            </sch:assert>

            <!-- Keep exceptions consistent -->
            <sch:assert test="if ($is_spacefilterinfo) then contains(current()/@name, 'FilterInfo') else true()">
                <sch:value-of select="current()/@name"/>: Name should be like XrSpace...FilterInfo... to match the pattern of existing structures.
            </sch:assert>

            <sch:assert test="if ($is_future_completion) then contains(current()/@name, 'Completion') else true()">
                <sch:value-of select="current()/@name"/>: Completion structs should be on the form Xr...Completion[EXT|KHR|VENDOR].
            </sch:assert>
        </sch:rule>

        <!-- handle creation with parents -->
        <sch:rule context="//commands/command[starts-with(proto/name/text(), 'xrCreate')][//types/type[@parent and @category = 'handle']/name/text() = ./param[last()]/type/text()]">

            <!-- TODO fix these exceptions at least for more-standard versions of the functionality -->
            <sch:let name="is_exception" value="current()/proto/name/text() = ('xrCreateHandMeshSpaceMSFT', 'xrCreateFacialTrackerHTC', 'xrCreatePersistedAnchorSpaceANDROID')" />
            <sch:let name="handle_name" value="current()/param[last()]/type/text()"/>
            <sch:let name="handle_type_node" value="//types/type[@parent and @category = 'handle'][name/text() = $handle_name]"/>
            <sch:let name="parent_handle" value="$handle_type_node/@parent"/>
            <sch:assert test="current()/param[1]/type/text() = $handle_type_node/@parent or $is_exception">
                <sch:value-of select="proto/name/text()"/>: Creating handle type <sch:value-of select="$handle_name"/> which has parent type <sch:value-of select="$parent_handle"/> but that is not the first parameter type: <sch:value-of select="current()/param[1]/type/text()"/> is. If you need a second handle in addition to the parent to create your new handle, pass the second handle in <sch:value-of select="current()/param[2]/type/text()"/>.
            </sch:assert>
        </sch:rule>

        <!-- xrCreate... commands -->
        <sch:rule context="commands/command[starts-with(proto/name/text(), 'xrCreate')]">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:let name="is_exception" value="$command_name = ('xrCreateSwapchainAndroidSurfaceKHR', 'xrCreateVulkanInstanceKHR', 'xrCreateVulkanDeviceKHR')"/>
            <sch:let name="param_count" value="count(current()/param)"/>
            <sch:assert test="$param_count = 2 or $param_count = 3 or $is_exception">
                <sch:value-of select="$command_name"/>: A "Create" function should have 2 (for XrInstance) or 3 parameters
            </sch:assert>

            <sch:let name="expected_handle_type" value="replace($command_name, 'xrCreate', 'Xr')"/>
            <sch:let name="handle_type_name" value="current()/param[last()]/type/text()"/>
            <!-- TODO finish this -->
            <!--
            <sch:assert test="$expected_handle_type = $handle_type_name or ($handle_type_name = 'XrSpace' and contains($expected_handle_type, 'Space')) or $is_exception">
                <sch:value-of select="$command_name"/>: Based on the name, we expected it would create a handle of type <sch:value-of select="$expected_handle_type"/>, but instead it appears to create <sch:value-of select="$handle_type_name"/>
            </sch:assert>
            -->
        </sch:rule>

        <!-- xrDestroy... commands -->
        <sch:rule context="commands/command[starts-with(proto/name/text(), 'xrDestroy')]">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:assert test="count(current()/param) = 1">
                <sch:value-of select="$command_name"/>: A "Destroy" function should not have more than one parameter
            </sch:assert>
            <!-- TODO remove the exception when OK to bump versions. -->
            <sch:assert test="current()/param/@externsync = 'true_with_children' or $command_name = 'xrDestroyDebugUtilsMessengerEXT'">
                <sch:value-of select="$command_name"/>: A "Destroy" function's parameter should have the attribute externsync="true_with_children"
            </sch:assert>

            <sch:let name="expected_handle_type" value="replace($command_name, 'xrDestroy', 'Xr')"/>
            <sch:assert test="$expected_handle_type = current()/param/type/text()">
                <sch:value-of select="$command_name"/>: Based on the name, we expected it would destroy a handle of type <sch:value-of select="$expected_handle_type"/>, but instead it destroys <sch:value-of select="current()/param/type/text()"/>
            </sch:assert>

        </sch:rule>
    </sch:pattern>

    <!-- Sizes -->
    <sch:pattern abstract="true" id="len_member">
        <!-- Context is the struct member whose name is size-related -->
        <sch:rule context="$contextElement">
            <sch:let name="struct_name" value="current()/../@name"/>
            <sch:let name="member_name" value="current()/name/text()"/>

            <sch:let name="not_size" value="$member_name = ('structSize', 'counterUnit', 'counterFlags') or $struct_name = ('XrSystemMarkerTrackingPropertiesANDROID', 'XrTrackableMarkerDatabaseEntryANDROID', 'XrSystemImageTrackingPropertiesANDROID', 'XrSystemQrCodeTrackingPropertiesANDROID', 'XrTrackableQrCodeConfigurationANDROID')"/>
            <sch:assert test="current()/type/text() = 'uint32_t' or $not_size">
                <sch:value-of select="$struct_name"/> member <sch:value-of select="$member_name"/> is named suggesting it is a size/length, but it is not uint32_t, the required size type.
            </sch:assert>

            <!-- these are fine, just not actually array sizes. Prefer renaming if possible before extending this condition. -->
            <sch:let name="not_array_size" value="$not_size
                                                  or contains($member_name, 'max')
                                                  or contains($member_name, 'recommended')
                                                  or $member_name = 'skeletonChangedCount'
                                                  or $struct_name = (
                                                    'XrSwapchainCreateInfo',
                                                    'XrSpaceQueryInfoFB',
                                                    'XrEventDataEventsLost',
                                                    'XrAppConsumedSwapchainPropertiesEXT',
                                                    'XrPlaneDetectorLocationEXT',
                                                    'XrRenderModelPropertiesEXT',
                                                    'XrSystemMarkerTrackingPropertiesANDROID',
                                                    'XrTrackableMarkerDatabaseEntryANDROID',
                                                    'XrTrackableQrCodeConfigurationANDROID')"/>
            <!-- TODO these are registry errors left in place for now, fix them-->
            <sch:let name="is_exception" value="$struct_name = ('XrTriangleMeshCreateInfoFB', 'XrFacialExpressionsHTC', 'XrPassthroughLayerCreateInfoANDROID', 'XrImageTrackerCreateInfoQCOM')"/>

            <sch:let name="sized_members" value="current()/../member[some $len in tokenize(@len, ',') satisfies $len = $member_name]"/>
            <sch:assert test="$sized_members or $not_array_size or $is_exception">
                <sch:value-of select="$struct_name"/> member <sch:value-of select="$member_name"/> is named suggesting it is a count/size, but no other members mention it in their 'len' attribute. Make sure each array/pointer has a specified len, or consider including "max" or "recommended" in the member name if there is no array for this parameter.
            </sch:assert>
            <!-- TODO rpavlik This feels more consistent to me, but failure to follow this rule doesn't confuse the generation scripts.
            <sch:assert test="if (current()/@optional) then
                                every $sized_member in $sized_members satisfies ($sized_member/@optional or $is_exception)
                              else
                                true()">
                <sch:value-of select="$struct_name"/>::<sch:value-of select="$member_name"/>: This size member is optional, but at least one of the members it bounds is not optional: <sch:value-of select="$sized_members" />
            </sch:assert>
            -->
            <sch:assert test="if (not(current()/@optional)) then
                                every $sized_member in $sized_members satisfies (count($sized_member/@optional) = 0 or $is_exception)
                              else
                                true()">
                <sch:value-of select="$struct_name"/>::<sch:value-of select="$member_name"/>: This count member is not optional, but at least one of the members with length bound by it is marked as optional: <sch:value-of select="$sized_members" />
            </sch:assert>

            <!-- Count element comes before the array(s) it affects, with no other elements in between. -->
            <sch:let name="len_member_pos" value="count(preceding-sibling::member)" />
            <sch:let name="array_member_pos" value="for $sized_member in $sized_members return count($sized_member/preceding-sibling::member)" />
            <sch:assert test="(every $array_pos in $array_member_pos satisfies ($array_member_pos > $len_member_pos)) or not($sized_members)">
                <sch:value-of select="$struct_name"/>::<sch:value-of select="$member_name"/>: This count member is field <sch:value-of select="$len_member_pos"/>, but at least one of the members with length bound by it appears earlier in the structure: positions are <sch:value-of select="$array_member_pos" /> for members <sch:value-of select="$sized_members/name/text()" /> respectively. Make sure the count precedes its arrays.
            </sch:assert>

            <sch:let name="arrays_start_right_after_count" value="min($array_member_pos) = $len_member_pos + 1" />
            <sch:assert test="$arrays_start_right_after_count or not($sized_members) or contains($member_name, 'CapacityInput')">
                <sch:value-of select="$struct_name"/>::<sch:value-of select="$member_name"/>: This count member is field <sch:value-of select="$len_member_pos"/>, but field <sch:value-of select="$len_member_pos + 1"/> is not an array bounded by it: All arrays bounded by <sch:value-of select="$member_name"/> should follow it immediately: <sch:value-of select="$sized_members/name/text()"/>. Either re-arrange fields to get the order right, or add the missing len attribute(s).
            </sch:assert>
            <!-- if the arrays don't start right after count, skip this check because it will be redundant. -->
            <sch:assert test="($len_member_pos + count($array_member_pos) = max($array_member_pos)) or not($arrays_start_right_after_count) or not($sized_members) or contains($member_name, 'CapacityInput') or $is_exception">
                <sch:value-of select="$struct_name"/>::<sch:value-of select="$member_name"/>: This count member is field <sch:value-of select="$len_member_pos"/>, and it is referenced by <sch:value-of select="count($array_member_pos)"/> arrays, but the last such array is not <sch:value-of select="$len_member_pos + count($array_member_pos)"/>: All arrays bounded by <sch:value-of select="$member_name"/> should follow it immediately and contiguously: <sch:value-of select="$sized_members/name/text()"/>. Either re-arrange fields to get the order right, or add the missing len attribute(s).
            </sch:assert>
        </sch:rule>
    </sch:pattern>
    <sch:pattern is-a="len_member">
        <sch:param name="contextElement" value="types/type/member[contains(name/text(), 'Size')]"/>
    </sch:pattern>
    <sch:pattern is-a="len_member">
        <sch:param name="contextElement" value="types/type/member[contains(name/text(), 'Capacity')]"/>
    </sch:pattern>
    <sch:pattern is-a="len_member">
        <sch:param name="contextElement" value="types/type/member[(contains(lower-case(name/text()), 'count')) and not(contains(name/text(), 'CountOutput'))]"/>
    </sch:pattern>

    <!-- The only thing using Size should be buffer, or things that aren't array field sizes, like a size input in a field -->
    <sch:pattern>
        <sch:rule context="types/type/member[contains(name/text(), 'Size')]">

            <sch:let name="struct_name" value="current()/../@name"/>
            <sch:let name="member_name" value="current()/name/text()"/>
            <sch:let name="sized_members" value="current()/../member[some $len in tokenize(@len, ',') satisfies $len = $member_name]"/>

            <sch:let name="basename" value="replace($member_name, 'Size', '')" />

            <sch:let name="is_exception" value="$struct_name = ('XrCubemapLightingDataANDROID')"/>

            <!-- For a size element, multiple sized buffers who have the same prefix as the size element are allowed, though camelcase is not strictly checked here. -->
            <sch:assert test="not($sized_members) or (every $array in $sized_members/name/text() satisfies ends-with(lower-case($array), lower-case($basename))) or $is_exception">
                <sch:value-of select="$struct_name" />::<sch:value-of select="$member_name" />: This member includes the word "Size", but bounds the size of one or more fields that do not end with the size member's prefix "<sch:value-of select="$basename" />" (<sch:value-of select="$sized_members/name/text()" />). Either rename the length field to use Count instead of Size, or rename the arrays to end with "<sch:value-of select="$basename" />".
            </sch:assert>

        </sch:rule>
    </sch:pattern>


    <!-- Handle rules -->
    <sch:pattern>
        <sch:rule context="types/type[@category='handle']">
            <sch:let name="handle_type_name" value="current()/name/text()" />
            <sch:assert test="current()/type/text() = 'XR_DEFINE_HANDLE'">
                <sch:value-of select="$handle_type_name" /> handle: the type element must contain only XR_DEFINE_HANDLE.
            </sch:assert>

            <sch:assert test="$handle_type_name = 'XrInstance' or current()/@parent">
                <sch:value-of select="$handle_type_name" /> handle: No parent handle specified. The only handle without a parent handle is XrInstance.
            </sch:assert>

            <!-- Validate that an XrObjectType exists for every handle -->
            <sch:let name="removed_prefix" value="replace($handle_type_name, '^Xr', '')" />
            <sch:let name="snake_case1" value="replace($removed_prefix, '(.)([A-Z][a-z]+)', '$1_$2')" />
            <sch:let name="snake_case2" value="replace($snake_case1, '([a-z0-9])([A-Z])', '$1_$2')" />
            <sch:let name="expected_object_type" value="concat('XR_OBJECT_TYPE_', upper-case($snake_case2))" />
            <sch:assert test="not(//enums[@name='XrObjectType']) or //enums[@name='XrObjectType']/enum[@name = $expected_object_type] or //enum[@extends = 'XrObjectType' and @name = $expected_object_type]">
                <sch:value-of select="$handle_type_name" /> handle: Expected XrObjectType enum <sch:value-of select="$expected_object_type" /> to be defined.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- constness of next in returnedonly -->
    <sch:pattern name="constness of parameters">
        <!-- look for input parameters -->
        <sch:rule context="commands/command/param">
            <sch:let name="is_const" value="starts-with(current()/text()[following-sibling::type][1], 'const ')" />
            <sch:let name="is_pointer" value="ends-with(normalize-space(current()/text()[preceding-sibling::type][1]), '*')" />

            <sch:let name="is_input_struct_param" value="$is_const and $is_pointer" />
            <sch:let name="is_output_struct_param" value="not($is_const) and $is_pointer" />

            <sch:let name="bare_type" value="current()/type/text()" />

            <sch:assert test="if ($is_input_struct_param) then count(types/type[@name = $bare_type]/@returnedonly) = 0 else true()">
                <sch:value-of select="$bare_type"/>: marked as returnedonly, but passed as a const parameter (input) to <sch:value-of select="current()/parent::command/proto/name/text()" />
            </sch:assert>
        </sch:rule>

        <!-- returnedonly structs -->
        <sch:rule context="types/type[@returnedonly and ./member/name/text() = 'next' and starts-with(@name, 'Xr')]">
            <!-- Event data structs must match XrEventDataBaseHeader, which has a const next pointer -->
            <sch:let name="event_data" value="current()/@parentstruct = 'XrEventDataBaseHeader' or current()/@name = 'XrEventDataBaseHeader'"/>
            <!-- These are system properties and are handled by the "Xr...Properties types" tests. -->
            <sch:let name="system_properties" value="current()/@structextends = 'XrSystemProperties'"/>
            <!-- TODO fix the exceptions we can -->
            <sch:let name="is_exception" value="current()/@name = ('XrExternalCameraOCULUS', 'XrPassthroughPreferencesMETA')"/>
            <sch:assert test="not(current()/member[name/text() = 'next']/text() = 'const ') or $is_exception or $event_data or $system_properties">
                <sch:value-of select="current()/@name"/>: All returnedonly structs are output structs, so next must be pointer to non-const. Fix the const-ness, or remove returnedonly if this is not supposed to be an output struct.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern>
        <!-- these commands are allowed to not take a handle as their first parameter: match them first so they skip the other rule. -->
        <sch:rule context="commands/command[proto/name/text() = ('xrEnumerateApiLayerProperties', 'xrEnumerateInstanceExtensionProperties', 'xrCreateInstance', 'xrInitializeLoaderKHR', 'xrNegotiateLoaderRuntimeInterface', 'xrNegotiateLoaderApiLayerInterface', 'xrCreateApiLayerInstance')]">
        </sch:rule>
        <sch:rule context="commands/command[proto/name]">
            <sch:let name="command_name" value="current()/proto/name/text()" />
            <sch:let name="first_param_type" value="current()/param[1]/type/text()" />

            <!-- All other commands should take a handle as their first argument. -->
            <sch:assert id="command.paramorder.handle" test="//types/type[@category = 'handle' and ./name[text() = $first_param_type]]">
                <sch:value-of select="$command_name" />: takes a first parameter that is not a handle: it is a <sch:value-of select="$first_param_type" />
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Param/member naming conventions: camelCase -->
    <sch:pattern>
        <sch:rule context="types/type[@category = ('struct', 'union')]/member">
            <sch:let name="type_name" value="current()/../@name" />
            <sch:let name="member_name" value="current()/name/text()" />

            <!-- TODO fix exceptions -->
            <sch:let name="is_exception" value="$type_name = 'XrApiLayerCreateInfo'"/>
            <sch:assert id="naming.camelcase.member" test="$is_exception or matches($member_name, '^[a-z]([a-z0-9]*)([A-Z][a-z0-9]*)*$')">
                <sch:value-of select="$type_name" /> member naming: The <sch:value-of select="$member_name" /> member does not match the struct camelCase convention.
            </sch:assert>
        </sch:rule>

        <sch:rule context="commands/command/param[name]">
            <sch:let name="command_name" value="current()/ancestor::command/proto/name/text()" />
            <sch:let name="param_name" value="current()/name/text()" />

            <sch:assert id="naming.camelcase.param" test="matches($param_name, '^[a-z]([a-z0-9]*)([A-Z][a-z0-9]*)*$')">
                <sch:value-of select="$command_name" /> param naming: The <sch:value-of select="$param_name" /> parameter does not match the param camelCase convention.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Bitmask naming convention: singular name before Flags/FlagBits -->
    <sch:pattern>
        <sch:rule context="types/type[@bitvalues]">
            <sch:let name="bitvalues_name" value="current()/@bitvalues" />
            <sch:let name="flags_name" value="current()/name/text()" />

            <!-- These are not actually plural and are false positives. -->
            <sch:let name="not_plural" value="$bitvalues_name = 'XrExternalCameraStatusFlagBitsOCULUS'
                                              or $flags_name = 'XrExternalCameraStatusFlagsOCULUS'"/>

            <!-- TODO fix exceptions -->
            <sch:let name="is_exception" value="$bitvalues_name = ('XrCompositionLayerSettingsFlagBitsFB', 'XrFacialExpressionBlendShapePropertiesFlagBitsML')
                                                or $flags_name = ('XrCompositionLayerSettingsFlagsFB', 'XrFacialExpressionBlendShapePropertiesFlagsML')"/>

            <sch:assert id="naming.bitmask.flagbits" test="$is_exception or $not_plural or not(matches($bitvalues_name, 'sFlagBits'))">
                <sch:value-of select="$bitvalues_name" /> naming: The type name should be singular before "FlagBits". Remove the pluralization or add to the "not_plural" set if this is a false positive.
            </sch:assert>
            <sch:assert id="naming.bitmask" test="$is_exception or $not_plural or not(matches($flags_name, 'sFlags'))">
                <sch:value-of select="$flags_name" /> naming: The type name should be singular before "Flags". Remove the pluralization or add to the "not_plural" set if this is a false positive.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Flags members with no initially-defined bits must be optional -->
    <sch:pattern name="Flags members with no initially-defined bits must be optional">
        <sch:rule context="types/type[@category='struct']/member[type/text() = //types/type[@category='bitmask']/name/text()]">
            <sch:let name="member_type" value="type/text()" />
            <sch:let name="struct_name" value="ancestor::type/@name" />
            <sch:let name="member_name" value="name/text()" />
            <sch:let name="bitvalues_name" value="//types/type[@category='bitmask' and name/text() = $member_type]/@bitvalues" />

            <sch:assert id="struct.flags_optional" test="//enums[@name=$bitvalues_name]/enum or @optional = 'true'">
                <sch:value-of select="$struct_name" />::<sch:value-of select="$member_name" />: Member of type <sch:value-of select="$member_type" /> must be marked optional="true" because the corresponding flags type <sch:value-of select="$bitvalues_name" /> has no bits initially defined.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Two call functions -->
    <!-- Detect two-call idiom commands structurally or via malformed Capacity/OutputCount
         names so violations are caught even when neither parameter ends with 'CapacityInput'
         or 'CountOutput'. -->
    <sch:pattern name="Two call function detection">
        <sch:rule context="commands/command">
            <sch:let name="command_name" value="proto/name/text()" />

            <!-- Non-const pointer output array with @len referencing another parameter in
                 this command, paired with optional="true" or a uint32_t* output parameter -->
            <sch:let name="two_call_arrays" value="param[
                @len
                and not(starts-with(normalize-space(text()[following-sibling::type][1]), 'const'))
                and ends-with(normalize-space(text()[preceding-sibling::type][1]), '*')
                and (
                    let $len_name := tokenize(@len, ',')[1],
                        $len_param := ../param[name/text() = $len_name]
                    return boolean($len_param) and (
                        @optional = 'true'
                        or $len_param/@optional = 'true'
                        or boolean(../param[
                            not(@len)
                            and type/text() = 'uint32_t'
                            and not(starts-with(normalize-space(text()[following-sibling::type][1]), 'const'))
                            and ends-with(normalize-space(text()[preceding-sibling::type][1]), '*')
                        ])
                    )
                )
            ]" />

            <sch:let name="has_misnamed_two_call_param" value="boolean(param[
                (contains(name/text(), 'Capacity') and not(ends-with(name/text(), 'CapacityInput')))
                or matches(name/text(), '(OutputCount|CountInput|InputCount)$')
            ])" />

            <!-- Pre-existing shipped commands in xr.xml that did not follow the naming convention -->
            <sch:let name="is_exception" value="$command_name = (
                'xrGetSerializedSceneFragmentDataMSFT',
                'xrEnumerateSupportedSemanticLabelSetsANDROID'
            )" />

            <!-- If at least one parameter already ends with 'CapacityInput' or 'CountOutput',
                 defer to the suffix-specific rules below so we do not emit duplicate errors. -->
            <sch:let name="has_canonical_suffix" value="boolean(param[
                ends-with(name/text(), 'CapacityInput')
                or ends-with(name/text(), 'CountOutput')
            ])" />

            <sch:assert id="naming.twocall.command.params" test="
                $is_exception
                or $has_canonical_suffix
                or (not($two_call_arrays) and not($has_misnamed_two_call_param))
            ">
                <sch:value-of select="$command_name" /> two call idiom: Two-call capacity and count parameters must be named '&lt;singularName&gt;CapacityInput' and '&lt;singularName&gt;CountOutput' per the style guide (got parameters: <sch:value-of select="string-join(param/name/text(), ', ')" />).
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- A command that fills a structure using the two call idiom (a non-const pointer to a structure with a
         CapacityInput member) must be able to return XR_ERROR_SIZE_INSUFFICIENT. -->
    <sch:pattern name="Two call structure output">
        <sch:rule context="commands/command/param[
            type/text() = //types/type[@category = 'struct' and member/name[ends-with(text(), 'CapacityInput')]]/@name
            and not(starts-with(normalize-space(text()[following-sibling::type][1]), 'const'))
            and ends-with(normalize-space(text()[preceding-sibling::type][1]), '*')]">
            <sch:let name="command_name" value="ancestor::command/proto/name/text()" />
            <!-- XrTrackedImageLocationsQCOM has two call member names, but its capacity is fixed by the image
                 tracker and there is no count request, so it never needs XR_ERROR_SIZE_INSUFFICIENT. -->
            <sch:let name="not_two_call" value="$command_name = 'xrLocateTrackedImagesQCOM'" />
            <sch:assert id="twocall.size_insufficient.struct" test="$not_two_call or 'XR_ERROR_SIZE_INSUFFICIENT' = tokenize(ancestor::command/@errorcodes, ',')">
                <sch:value-of select="$command_name" /> two call idiom: Parameter <sch:value-of select="name/text()" /> is a <sch:value-of select="type/text()" /> output with a capacity member, so the errorcodes must include XR_ERROR_SIZE_INSUFFICIENT (see the Buffer Size Parameters section).
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern>
        <sch:rule context="commands/command/param[ends-with(name/text(), 'CountOutput')]">
            <sch:let name="command_name" value="current()/ancestor::command/proto/name/text()" />
            <sch:let name="param_name" value="current()/name/text()" />

            <sch:assert test="not(@optional)">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$param_name" /> param must not have the attribute "optional".
            </sch:assert>

            <sch:assert test="type/text() = 'uint32_t'">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$param_name" /> param must be uint32_t.
            </sch:assert>
            <sch:assert test="ends-with(normalize-space(current()/text()[preceding-sibling::type][1]), '*')">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$param_name" /> param must be a pointer.
            </sch:assert>

            <sch:let name="basename" value="replace($param_name, 'CountOutput', '')" />
            <sch:let name="other_param" value="concat($basename, 'CapacityInput')" />
            <sch:assert test="current()/ancestor::command/param/name[text() = $other_param]">
                <sch:value-of select="$command_name" /> two call idiom: Has a parameter named <sch:value-of select="$param_name" />
                    but none named <sch:value-of select="$other_param" /> as expected by the style guide for two call idiom.
            </sch:assert>
            <!-- We don't bother looking for the array here, we only do it in the other parameter. -->
        </sch:rule>
    </sch:pattern>

    <sch:pattern>
        <sch:rule context="commands/command/param[ends-with(name/text(), 'CapacityInput')]">
            <sch:let name="command_name" value="current()/ancestor::command/proto/name/text()" />
            <sch:let name="param_name" value="current()/name/text()" />

            <sch:assert test="@optional = 'true'">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$param_name" /> param must have the attribute optional="true"
            </sch:assert>
            <sch:assert test="type/text() = 'uint32_t'">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$param_name" /> param of <sch:value-of select="$command_name" /> must be uint32_t.
            </sch:assert>
            <sch:assert test="not(ends-with(normalize-space(current()/text()[preceding-sibling::type][1]), '*'))">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$param_name" /> param of <sch:value-of select="$command_name" /> must not be a pointer.
            </sch:assert>

            <sch:let name="basename" value="replace($param_name, 'CapacityInput', '')" />
            <sch:let name="other_param" value="concat($basename, 'CountOutput')" />
            <sch:assert test="current()/ancestor::command/param/name[text() = $other_param]">
                <sch:value-of select="$command_name" /> two call idiom: Has a parameter named <sch:value-of select="$param_name" /> but none named <sch:value-of select="$other_param" /> as expected by the style guide for two call idiom.
            </sch:assert>
            <sch:assert id="twocall.size_insufficient" test="'XR_ERROR_SIZE_INSUFFICIENT' = tokenize(current()/ancestor::command/@errorcodes, ',')">
                <sch:value-of select="$command_name" /> two call idiom: Has a parameter named <sch:value-of select="$param_name" />, so its errorcodes must include XR_ERROR_SIZE_INSUFFICIENT (see the Buffer Size Parameters section).
            </sch:assert>

            <sch:let name="basename_len" value="string-length($basename)" />
            <!-- Compute the array name: either buffer (if basename is $buffer), otherwise the plural of $basename -->
            <sch:let name="array_name" value="
                        if ($basename = 'buffer') then
                        'buffer'
                        else if (ends-with($basename, 'y')) then
                        concat(substring($basename, 1, $basename_len - 1), 'ies')
                        else if (ends-with($basename, 'ex')) then
                        concat(substring($basename, 1, $basename_len - 2), 'ices')
                        else if (ends-with($basename, 'child')) then
                        concat($basename, 'ren')
                        else
                        concat($basename, 's')
                        " />
            <sch:assert id="naming.twocall.command.array" test="current()/ancestor::command/param/name[text() = $array_name]">
                <sch:value-of select="$command_name" /> two call idiom: Has a parameter named <sch:value-of select="$param_name" /> but no array param named <sch:value-of select="$array_name" /> as expected by the style guide for two call idiom.  Ensure the prefix '<sch:value-of select="$basename" />' is singular and your array parameter is pluralized accordingly.
            </sch:assert>

            <!-- the "if($array)" keeps us from spamming about arrays we can't find -->
            <sch:let name="array" value="current()/ancestor::command/param[name/text() = $array_name]" />
            <sch:assert test="if ($array) then $array/@len = $param_name else true()">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$array/name/text()" /> param must have have the attribute len="<sch:value-of select="$param_name" />"
            </sch:assert>
            <sch:assert test="if ($array) then $array/@optional = 'true' else true()">
                <sch:value-of select="$command_name" /> two call idiom: The <sch:value-of select="$array/name/text()" /> param must have the attribute optional="true"
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern>
        <sch:rule context="types/type/member[ends-with(name/text(), 'CountOutput')]">
            <sch:let name="type_name" value="current()/../@name" />
            <sch:let name="member_name" value="current()/name/text()" />

            <sch:assert test="@optional">
                <sch:value-of select="$type_name" /> two call idiom struct: The <sch:value-of select="$member_name" /> member must have the attribute optional="true"
            </sch:assert>
            <sch:assert test="type/text() = 'uint32_t'">
                <sch:value-of select="$type_name" /> two call idiom struct: The <sch:value-of select="$member_name" /> member must be uint32_t.
            </sch:assert>
            <sch:let name="is_exception" value="$type_name = ('XrTrackablePlaneANDROID')"/>
            <sch:assert test="$is_exception or not(ends-with(normalize-space(current()/text()[preceding-sibling::type][1]), '*'))">
                <sch:value-of select="$type_name" /> two call idiom struct: The <sch:value-of select="$member_name" /> member must not be a pointer.
            </sch:assert>

            <sch:let name="basename" value="replace($member_name, 'CountOutput', '')" />
            <sch:let name="other_param" value="concat($basename, 'CapacityInput')" />
            <sch:assert test="current()/../member/name[text() = $other_param]">
                <sch:value-of select="$type_name" /> two call idiom struct: Has a member named <sch:value-of select="$member_name" /> but none named <sch:value-of select="$other_param" /> as expected by the style guide for two call idiom.
            </sch:assert>

        </sch:rule>
    </sch:pattern>

    <sch:pattern>
        <sch:rule context="types/type/member[ends-with(name/text(), 'CapacityInput')]">
            <sch:let name="type_name" value="current()/../@name" />
            <sch:let name="member_name" value="current()/name/text()" />

            <sch:assert test="@optional">
                <sch:value-of select="$type_name" /> two call idiom struct: The <sch:value-of select="$member_name" /> member must have the attribute optional="true"
            </sch:assert>
            <sch:assert test="type/text() = 'uint32_t'">
                <sch:value-of select="$type_name" /> two call idiom struct: The <sch:value-of select="$member_name" /> member must be uint32_t.
            </sch:assert>
            <sch:assert test="not(ends-with(normalize-space(current()/text()[preceding-sibling::type][1]), '*'))">
                <sch:value-of select="$type_name" /> two call idiom struct: The <sch:value-of select="$member_name" /> member must not be a pointer
            </sch:assert>

            <!-- Relax the rule if this struct is extending another struct. -->
            <sch:let name="structextends_names" value="current()/../@structextends"/>
            <sch:let name="structextends_count" value="count(tokenize($structextends_names,','))"/>
            <!-- TODO validate one of the extended structs in the next chain has an "output" parameter  -->

            <sch:let name="basename" value="replace($member_name, 'CapacityInput', '')" />
            <sch:let name="other_param" value="concat($basename, 'CountOutput')" />
            <sch:assert test="current()/../member/name[text() = $other_param] or $structextends_count > 0">
                <sch:value-of select="$type_name" /> two call idiom struct: Has a member named <sch:value-of select="$member_name" /> but none named <sch:value-of select="$other_param" /> as expected by the style guide for two call idiom.
            </sch:assert>


            <sch:let name="basename_len" value="string-length($basename)" />
            <!-- Compute the array name: either buffer (if basename is buffer), otherwise the plural of $basename -->
            <sch:let name="array_name" value="
                        if ($basename = 'buffer') then
                        'buffer'
                        else if (ends-with($basename, 'y')) then
                        concat(substring($basename, 1, $basename_len - 1), 'ies')
                        else if (ends-with($basename, 'ex')) then
                        concat(substring($basename, 1, $basename_len - 2), 'ices')
                        else if (ends-with($basename, 'child')) then
                        concat($basename, 'ren')
                        else
                        concat($basename, 's')
                        " />

            <!-- find all members that start with $basename or are $array_name or use that capacity as len, but are not CapacityInput or CountOutput -->
            <sch:let name="matching_arrays" value="current()/../member/name[text() != $member_name and text() != $other_param and (text() = $array_name or starts-with(text(), $basename))] |
                                                 current()/../member[@len = $member_name]/name"/>
            <sch:let name="num_matching_arrays" value="count($matching_arrays)"/>

            <sch:let name="is_exception" value="$type_name = (
                'XrHandMeshIndexBufferMSFT',
                'XrHandMeshVertexBufferMSFT',
                'XrControllerModelPropertiesMSFT',
                'XrControllerModelStateMSFT',
                'XrHandTrackingMeshFB',
                'XrFaceStateANDROID',
                'XrRaycastHitResultsANDROID'
            )"/>

            <!-- One apparent array: Must be named $array_name -->
            <sch:assert id="naming.twocallpartialprefix.struct" test="if ($num_matching_arrays = 1 and not($is_exception)) then
                                $matching_arrays/text() = $array_name
                              else
                                true()">
                <sch:value-of select="$type_name" /> two call idiom struct, one apparent array: Has a member named <sch:value-of select="$member_name" /> but possible array member '<sch:value-of select="$matching_arrays/text()" separator=", "/>' not named '<sch:value-of select="$array_name" />' as expected by the style guide for two call idiom. Your array member may be named incorrectly, possibly with extra words added.
            </sch:assert>

            <!-- More than one apparent array: Must be named starting with $basename and ending in 's' -->
            <sch:assert id="naming.twocallpartialprefix.struct.multiple" test="if ($num_matching_arrays > 1 and not($is_exception)) then
                                every $matching_array in $matching_arrays satisfies ((starts-with($matching_array/text(), $basename) and ends-with($matching_array/text(), 's')) or $matching_array/text() = $array_name)
                              else
                                true()">
                <sch:value-of select="$type_name" /> two call idiom struct, more than one apparent array: Has a member named <sch:value-of select="$member_name" separator=", " /> but inconsistent array members named <sch:value-of select="$matching_arrays/text()" separator=", "/>. They should all share the same longest prefix '<sch:value-of select="$basename"/>' and end in 's', per the style guide for two call idiom. Your array members may be named incorrectly.
            </sch:assert>

            <!-- no apparent arrays is an error... -->
            <sch:assert id="naming.twocall.struct" test="$num_matching_arrays > 0 or $is_exception">
                <sch:value-of select="$matching_arrays"/>
                <sch:value-of select="$type_name" /> two call idiom struct, no apparent arrays: Has a member named <sch:value-of select="$member_name" /> but no array member named <sch:value-of select="$array_name" /> as expected by the style guide for two call idiom. Your array member may be named incorrectly.
            </sch:assert>

            <!-- the "if ($array)" keeps us from spamming about arrays we can't find -->
            <sch:let name="array" value="current()/../member[(name/text() = $array_name) or (starts-with(name/text(), $basename) and ends-with(name/text(), 's'))]" />
            <sch:let name="array_names" value="$array/name" />

            <sch:assert id="naming.twocall.struct.len" test="if ($array) then $array/@len = $member_name else true()">
                <sch:value-of select="$type_name" /> two call idiom struct: Array member(s) <sch:value-of select="$array_names" separator=", " /> must have len="<sch:value-of select="$member_name" />"
            </sch:assert>
            <sch:assert id="naming.twocall.struct.optional" test="if ($array) then $array/@optional = 'true' else true()">
                <sch:value-of select="$type_name" /> two call idiom struct: Array member(s) <sch:value-of select="$array_names" separator=", " /> must have the attribute optional="true"
            </sch:assert>

        </sch:rule>
    </sch:pattern>

    <!-- Somewhat-generic rules checking that everything "require"d or "include"d actually exists. -->
    <sch:pattern abstract="true" id="requiredEnum">
        <sch:rule context="$contextElement[$attribute]">
            <sch:let name="attr_val" value="current()/$attribute"/>
            <sch:assert test="/registry/types/type[@name=$attr_val] or /registry/types/type/name[text()=$attr_val] or /registry/enums/enum[@name=$attr_val]">
                Cannot <sch:value-of select="$action"/> enum <sch:value-of select="$attr_val"/> which does not exist.
                Error found in <sch:value-of select="current()/../../name()"/>: <sch:value-of select="current()/../../@name"/>: <sch:value-of select="current()/../@comment"/>.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern is-a="requiredEnum" name="Core features include valid enums">
        <sch:param name="contextElement" value="feature/require/enum[not(@extends)]"/>
        <sch:param name="attribute" value="@name"/>
        <sch:param name="action" value="'include'"/>
    </sch:pattern>

    <sch:pattern abstract="true" id="requiredRefNameAttrOrTag">
        <sch:rule context="$contextElement[@name]">
            <sch:let name="name_attr_val" value="current()/@name"/>
            <sch:let name="context_name" value="if (current()/../@comment) then
                                                concat(current()/../../name(), ' ', current()/../../@name, ' (', current()/../@comment, ')')
                                                else
                                                concat(current()/../../name(), ' ', current()/../../@name)"/>
            <sch:assert id="require.command" test="$candidates[@name=$name_attr_val] or $candidates/descendant::name[text()=$name_attr_val]">
                <sch:value-of select="$context_name"/>: Cannot require <sch:value-of select="$tag"/> item <sch:value-of select="$name_attr_val"/> which does not exist.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern is-a="requiredRefNameAttrOrTag" name="Require valid type">
        <sch:param name="contextElement" value="//require/type"/>
        <sch:param name="tag" value="'type'"/>
        <sch:param name="candidates" value="/registry/types/type"/>
    </sch:pattern>
    <sch:pattern is-a="requiredRefNameAttrOrTag" name="Require valid command">
        <sch:param name="contextElement" value="//require/command"/>
        <sch:param name="tag" value="'type'"/>
        <sch:param name="candidates" value="/registry/commands/command"/>
    </sch:pattern>

    <!--
         The converse of the two patterns above: everything defined in <types> or
         <commands> must also be pulled in by the <require> of at least one
         <feature> or <extension>.
    -->
    <sch:pattern name="Defined types must be required by a feature or extension">
        <sch:let name="required_type_names" value="//require/type/@name"/>
        <sch:rule context="types/type[@category][@name or name]">
            <sch:let name="defined_type_name" value="if (@name) then @name else name/text()"/>
            <sch:assert id="defined.type.unrequired" test="$required_type_names = $defined_type_name">
                Type <sch:value-of select="$defined_type_name"/> is defined but is not named in the &lt;require&gt; of any feature or extension, so genxr cannot tell what provides it.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Defined commands must be required by a feature or extension">
        <sch:let name="required_command_names" value="//require/command/@name"/>
        <sch:rule context="commands/command[@name or proto/name]">
            <sch:let name="defined_command_name" value="if (@name) then @name else proto/name/text()"/>
            <sch:assert id="defined.command.unrequired" test="$required_command_names = $defined_command_name">
                Command <sch:value-of select="$defined_command_name"/> is defined but is not named in the &lt;require&gt; of any feature or extension, so genxr cannot tell what provides it.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern abstract="true" id="requiredRefNameAttr">
        <sch:rule context="$contextElement[@name]">
            <sch:let name="name_attr_val" value="current()/@name"/>
            <sch:let name="context_name" value="if (current()/../@comment) then
                                                    concat(current()/../../name(), ' ', current()/../../@name, ' (', current()/../@comment, ')')
                                                else
                                                    concat(current()/../../name(), ' ', current()/../../@name)"/>
            <sch:assert test="$candidates[@name=$name_attr_val]">
                <sch:value-of select="$context_name"/>: Cannot require <sch:value-of select="$tag"/> item <sch:value-of select="$name_attr_val"/> which does not exist.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <!-- Interaction Profiles -->

    <sch:pattern name="Interaction Profile naming">
        <sch:rule context="interaction_profiles/interaction_profile">
            <sch:assert test="starts-with(@name, '/interaction_profiles/')">
                Interaction Profile <sch:value-of select="@name" /> (<sch:value-of select="@title" />): Name is a path that must start with /interaction_profiles/
            </sch:assert>

            <!-- https://registry.khronos.org/OpenXR/specs/1.0/html/xrspec.html#semantic-path-interaction-profiles -->
            <!-- we seem to allow both tags and vendor authors here -->
            <sch:let name="vendor-tags" value="//tags/tag/@name/lower-case(.)"/>
            <sch:let name="vendor-authors" value="//tags/tag/@author/lower-case(.)"/>
            <!-- TODO fix exceptions (samsung, hp are not vendor tags) -->
            <sch:let name="is_exception" value="current()/@name = ('/interaction_profiles/samsung/odyssey_controller', '/interaction_profiles/hp/mixed_reality_controller')"/>

            <sch:let name="extension-vendor-author" value="replace(@name/tokenize(., '/')[3], 'x[0-9]*$', '')"/>
            <sch:assert test="$extension-vendor-author = $vendor-authors or $extension-vendor-author = $vendor-tags or $is_exception">
                Interaction Profile '<sch:value-of select="@name" />' must include a vendor tag (but we got '<sch:value-of select="$extension-vendor-author" />')
            </sch:assert>
        </sch:rule>
    </sch:pattern>


    <sch:pattern name="Interaction Profile Component naming">
        <!-- https://registry.khronos.org/OpenXR/specs/1.0/html/xrspec.html#semantic-path-standard-identifiers -->
        <!-- we also allow `palm` here -->
        <sch:let name="standard-identifiers" value="'^(a|b|back|aim|dpad_down|dpad_up|dpad_left|dpad_right|grip|grip_surface|haptic|haptic_left|haptic_right|haptic_left_trigger|haptic_right_trigger|home|menu|mute_mic|palm|select|shoulder|shoulder_left|shoulder_right|squeeze|system|thumbrest|thumbstick|thumbstick_left|thumbstick_right|trackpad|trigger|trigger_left|trigger_right|view|volume_up|volume_down|x|y|stylus|thumb_resting_surfaces|trigger_curl|trigger_slide|haptic_trigger|haptic_thumb|primary|secondary)$'"/>
        <!-- https://registry.khronos.org/OpenXR/specs/1.0/html/xrspec.html#_standard_components -->
        <!-- we also allow the dpad identifiers here too -->
        <!-- we also allow `dpad_center` which is not listed in the spec -->
        <sch:let name="standard-components" value="'^click|dpad_down|dpad_up|dpad_left|dpad_right|dpad_center|force|pose|touch|twist|value|x|y$'"/>

        <sch:rule context="//interaction_profiles/interaction_profile/component">
            <sch:assert test="starts-with(@subpath, '/input/') or starts-with(@subpath, '/output/')">
                Interaction Profile component '<sch:value-of select="@subpath" />' must start with /input/ or /output/
            </sch:assert>

            <sch:let name="identifier-name" value="@subpath/tokenize(., '/')[3]"/>
            <sch:let name="component-name" value="@subpath/tokenize(., '/')[4]"/>
            <sch:let name="vendor-tags" value="//tags/tag/@name/lower-case(.)"/>
            <!-- Vendor tag could be of the form VENDORX1 and the identifier & component names must match that -->
            <sch:let name="interaction-profile-vendor-tag" value="lower-case(../@name/tokenize(., '_')[last()])"/>
            <sch:let name="identifier-name-vendor-tag" value="tokenize(@subpath/tokenize(., '/')[3], '_')[last()]"/>
            <sch:let name="component-name-vendor-tag" value="tokenize(@subpath/tokenize(., '/')[4], '_')[last()]"/>

            <sch:assert test="matches($identifier-name, $standard-identifiers) or $identifier-name-vendor-tag = $vendor-tags or $identifier-name-vendor-tag = $interaction-profile-vendor-tag">
                Interaction Profile subpath (<sch:value-of select="@subpath" />) must include a standard identifier (but we got '<sch:value-of select="$identifier-name" />') or the identifier must end in _VENDOR (got '<sch:value-of select="$identifier-name-vendor-tag" />')
            </sch:assert>

            <sch:assert test="not($component-name) or matches($component-name, $standard-components) or $component-name-vendor-tag = $vendor-tags or $component-name-vendor-tag = $interaction-profile-vendor-tag">
                Interaction Profile subpath (<sch:value-of select="@subpath" />) must include a standard component (but we got '<sch:value-of select="$component-name" />') or the component must end in _VENDOR (got '<sch:value-of select="$component-name-vendor-tag" />')
            </sch:assert>

            <!-- https://registry.khronos.org/OpenXR/specs/1.0/html/xrspec.html#_output_paths -->
            <sch:assert test="not(contains($identifier-name, 'haptic')) or starts-with($identifier-name, 'haptic')">
                Interaction Profile component (<sch:value-of select="$identifier-name" />) contains the word haptic but it is not at the start of the component.
            </sch:assert>
        </sch:rule>

        <sch:rule context="extensions/extension/require/extend[@interaction_profile_path]">
            <sch:let name="existing-profiles" value="//interaction_profiles/interaction_profile/@name"/>
            <sch:assert test="@interaction_profile_path = $existing-profiles">
                Interaction Profile path wants to extend '<sch:value-of select="@interaction_profile_path" />' but the profile does not exist to extend.
            </sch:assert>
        </sch:rule>

        <sch:rule context="//extensions/extension/require/extend[@interaction_profile_path]/component">
            <!-- TODO: This is duplication of the above check for component path names - can we remove the duplication? -->
            <sch:assert test="starts-with(@subpath, '/input/') or starts-with(@subpath, '/output/')">
                Interaction Profile component (<sch:value-of select="@subpath" />) must start with /input/ or /output/
            </sch:assert>

            <sch:let name="identifier-name" value="@subpath/tokenize(., '/')[3]"/>
            <sch:let name="component-name" value="@subpath/tokenize(., '/')[4]"/>
            <sch:let name="vendor-tags" value="//tags/tag/@name/lower-case(.)"/>
            <!-- Vendor tag could be of the form VENDORX1 and the identifier & component names must match that -->
            <sch:let name="vendor-tag" value="concat('_', lower-case(../../../@name/tokenize(., '_')[2]))"/>
            <sch:let name="identifier-name-vendor-tag" value="tokenize(@subpath/tokenize(., '/')[3], '_')[last()]"/>
            <sch:let name="component-name-vendor-tag" value="tokenize(@subpath/tokenize(., '/')[4], '_')[last()]"/>

            <sch:assert test="matches($identifier-name, $standard-identifiers) or $identifier-name-vendor-tag = $vendor-tags or ends-with($identifier-name, $vendor-tag)">
                Interaction Profile subpath '<sch:value-of select="@subpath" />' must include a standard identifier (but we got '<sch:value-of select="$identifier-name" />'), or the identifier must end in _VENDOR or _VENDORX# (got '<sch:value-of select="$identifier-name-vendor-tag" />')
            </sch:assert>

            <sch:assert test="not($component-name) or matches($component-name, $standard-components) or $component-name-vendor-tag = $vendor-tags or ends-with($component-name, $vendor-tag)">
                Interaction Profile subpath '<sch:value-of select="@subpath" />' must include a standard component (but we got '<sch:value-of select="$component-name" />'), or the component must end in _VENDOR (got '<sch:value-of select="$component-name-vendor-tag" />')
            </sch:assert>

            <!-- https://registry.khronos.org/OpenXR/specs/1.0/html/xrspec.html#_output_paths -->
            <sch:assert test="not(contains($identifier-name, 'haptic')) or starts-with($identifier-name, 'haptic')">
                Interaction Profile component (<sch:value-of select="$identifier-name" />) contains the word haptic but it is not at the start of the component.
            </sch:assert>
        </sch:rule>

        <sch:rule context="extensions/extension/require/interaction_profile[@name]">
            <sch:let name="vendor-tag" value="concat('_', lower-case(../../@name/tokenize(., '_')[2]))"/>
            <sch:let name="is_exception" value="current()/@name = (
                '/interaction_profiles/ext/eye_gaze_interaction',
                '/interaction_profiles/huawei/controller',
                '/interaction_profiles/microsoft/hand_interaction',
                '/interaction_profiles/samsung/odyssey_controller',
                '/interaction_profiles/hp/mixed_reality_controller',
                '/interaction_profiles/htc/vive_cosmos_controller',
                '/interaction_profiles/htc/vive_focus3_controller',
                '/interaction_profiles/htc/hand_interaction',
                '/interaction_profiles/htc/vive_wrist_tracker',
                '/interaction_profiles/ml/ml2_controller',
                '/interaction_profiles/bytedance/pico_neo3_controller',
                '/interaction_profiles/bytedance/pico4_controller',
                '/interaction_profiles/bytedance/pico_g3_controller',
                '/interaction_profiles/facebook/touch_controller_pro',
                '/interaction_profiles/meta/touch_controller_plus',
                '/interaction_profiles/varjo/xr-4_controller'
                )"/>
            <sch:let name="is_khr" value="$vendor-tag = '_khr'"/>
            <sch:assert id="interaction_profile_name.ext" test="ends-with(@name, $vendor-tag) or $is_exception or $is_khr">
                Interaction Profile name must end with vendor tag _vendor ('<sch:value-of select="$vendor-tag" />'). '<sch:value-of select="@name" />' if it is introduced in a non-KHR extension.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="grip_surface/palm_pose/poke/pinch validation for interaction profiles">
        <sch:rule context="interaction_profiles/interaction_profile[component[@subpath='/input/grip/pose']]">
            <!-- /interaction_profiles/htc/hand_interaction hands hand_htc/left, hand_htc/right -->
            <sch:let name="is_palm_pose_negative_exception" value="current()/@name = (
                '/interaction_profiles/htc/hand_interaction'
            )"/>

            <!-- /interaction_profiles/htc/hand_interaction hands hand_htc/left, hand_htc/right -->
            <!-- See https://gitlab.khronos.org/openxr/openxr/-/merge_requests/3884 for vive_tracker_htcx discussion -->
            <sch:let name="is_grip_surface_negative_exception" value="current()/@name = (
                '/interaction_profiles/htc/hand_interaction',
                '/interaction_profiles/htc/vive_tracker_htcx'
            )"/>

            <sch:let name="profile_name" value="@name"/>

            <!-- An interaction profile can have a grip without having hands... -->
            <!-- But if it has grip and no hands, it should not have palm_pose... -->
            <sch:let name="has_left_or_right_hand" value="current()/user_path[@path='/user/hand/left' or @path='/user/hand/right']" />

            <!-- XR_EXT_palm_pose -->
            <sch:let name="has_extend_palm_pose" value="//extend[@interaction_profile_path=$profile_name]/component[@subpath='/input/palm_ext/pose']"/>

            <!-- grip_surface -->
            <sch:let name="has_grip_surface_direct" value="current()/component[@subpath='/input/grip_surface/pose']"/>
            <sch:let name="has_grip_surface_extend" value="//extend[@interaction_profile_path=$profile_name]/component[@subpath='/input/grip_surface/pose']"/> <!-- grip_surface components inside an extend tag for this profile -->
            <sch:let name="has_grip_surface_khr_maint1_extend" value="$has_grip_surface_extend[ancestor::require[@depends='XR_KHR_maintenance1'] or ancestor::extension[@name='XR_KHR_maintenance1']]"/>
            <sch:let name="has_grip_surface_openxr_1_1_extend" value="$has_grip_surface_extend[ancestor::require[@depends='XR_VERSION_1_1'] or ancestor::feature[@name='XR_VERSION_1_1']]"/>

            <!-- XR_EXT_hand_interaction -->
            <sch:let name="has_grip_direct" value="current()/component[@subpath='/input/grip/pose']"/>
            <sch:let name="has_aim_direct" value="current()/component[@subpath='/input/aim/pose']"/>

            <sch:let name="has_poke_ext_direct" value="current()/component[@subpath='/input/poke_ext/pose']"/>
            <sch:let name="has_extend_poke_ext_pose" value="//extend[@interaction_profile_path=$profile_name]/component[@subpath='/input/poke_ext/pose']"/>

            <sch:let name="has_pinch_ext_direct" value="current()/component[@subpath='/input/pinch_ext/pose']"/>
            <sch:let name="has_extend_pinch_ext_pose" value="//extend[@interaction_profile_path=$profile_name]/component[@subpath='/input/pinch_ext/pose']"/>

            <!-- XR_EXT_palm_pose -->

            <!-- XR_EXT_palm_pose requires the path for left/right exists -->
            <!-- It does not explicitly specify that it only should be used when grip is available but... -->
            <sch:assert id="grip_surface_palm_pose.missing_palm_pose" test="not($has_left_or_right_hand) or $has_extend_palm_pose">
                Interaction Profile '<sch:value-of select="$profile_name"/>' exposes grip pose for left/right hand top level paths but is missing XR_EXT_palm_pose input/palm_ext/pose pose.
            </sch:assert>

            <!-- On the other hand (hahaha), it should not be exposed if this profile is not for a left or right hand -->
            <sch:assert test="$is_palm_pose_negative_exception or $has_left_or_right_hand or not($has_extend_palm_pose)">
                Interaction Profile '<sch:value-of select="$profile_name"/>' does not have left/right hand top level paths, but exposes input/palm_ext/pose anyway contrary to spec.
            </sch:assert>

            <!-- XR_KHR_maintenance1 -->

            <sch:assert id="grip_surface_palm_pose.missing_grip_surface" test="not($has_left_or_right_hand) or $has_grip_surface_direct or $has_grip_surface_khr_maint1_extend">
                Interaction Profile '<sch:value-of select="$profile_name"/>' exposes grip pose for left/right hand top level paths, but is missing input/grip_surface/pose (through XR_KHR_maintenance1 or directly).
            </sch:assert>

            <!-- On the other hand (hahaha), it should not be exposed if this profile is not for a left or right hand -->
            <sch:assert test="$is_grip_surface_negative_exception or $has_left_or_right_hand or not($has_grip_surface_direct | $has_grip_surface_khr_maint1_extend)">
                Interaction Profile '<sch:value-of select="$profile_name"/>' does not have left/right hand top level paths, but exposes input/grip_surface/pose anyway (through XR_KHR_maintenance1 or directly) contrary to spec.
            </sch:assert>

            <!-- XR_VERSION_1_1 -->

            <sch:assert id="grip_surface_palm_pose.missing_grip_surface_1_1" test="not($has_left_or_right_hand) or $has_grip_surface_direct or $has_grip_surface_openxr_1_1_extend">
                Interaction Profile '<sch:value-of select="$profile_name"/>' exposes grip pose for left/right hand top level paths, but is missing OpenXR 1.1 input/grip_surface/pose pose.
            </sch:assert>

            <!-- On the other hand (hahaha), it should not be exposed if this profile is not for a left or right hand -->
            <sch:assert test="$is_grip_surface_negative_exception or $has_left_or_right_hand or not($has_grip_surface_direct | $has_grip_surface_openxr_1_1_extend)">
                Interaction Profile '<sch:value-of select="$profile_name"/>' does not have left/right hand top level paths, but exposes input/grip_surface/pose anyway (through 1.1 or directly) contrary to spec.
            </sch:assert>

            <!-- XR_EXT_hand_interaction -->
            <sch:assert test="not($has_left_or_right_hand) or ($has_grip_direct and $has_aim_direct)">
                Interaction Profile '<sch:value-of select="$profile_name"/>' supports left/right hand top level paths, but is missing input/aim/pose, required by XR_EXT_hand_interaction.
            </sch:assert>
            <sch:assert id="grip_surface_palm_pose.missing_poke_ext" test="not($has_left_or_right_hand) or ($has_poke_ext_direct or $has_extend_poke_ext_pose)">
                Interaction Profile '<sch:value-of select="$profile_name"/>' supports left/right hand top level paths, but is missing input/poke_ext/pose, required by XR_EXT_hand_interaction.
            </sch:assert>
            <sch:assert id="grip_surface_palm_pose.missing_pinch_ext" test="not($has_left_or_right_hand) or ($has_pinch_ext_direct or $has_extend_pinch_ext_pose)">
                Interaction Profile '<sch:value-of select="$profile_name"/>' supports left/right hand top level paths, but is missing input/pinch_ext/pose, required by XR_EXT_hand_interaction.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="dpad_binding thumbstick for interaction profiles">
        <sch:rule context="interaction_profiles/interaction_profile[component[@subpath='/input/thumbstick']]">
            <sch:let name="profile_name" value="@name"/>

            <sch:let name="other_ext_plus_dpad_extending_profile" value="//extensions/extension/require[@depends='XR_EXT_dpad_binding']/extend[@interaction_profile_path=$profile_name]"/>
            <sch:let name="has_extend_thumbstick_dpad_up" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_up']"/>
            <sch:let name="has_extend_thumbstick_dpad_down" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_down']"/>
            <sch:let name="has_extend_thumbstick_dpad_left" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_left']"/>
            <sch:let name="has_extend_thumbstick_dpad_right" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_right']"/>
            <sch:let name="has_extend_thumbstick_dpad" value="$has_extend_thumbstick_dpad_up and $has_extend_thumbstick_dpad_down and $has_extend_thumbstick_dpad_left and $has_extend_thumbstick_dpad_right"/>

            <sch:let name="dpad_binding_extending_profile" value="//extensions/extension[@name='XR_EXT_dpad_binding']/require/extend[@interaction_profile_path=$profile_name]"/>
            <sch:let name="has_extend_thumbstick_dpad_up_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/thumbstick/dpad_up']"/>
            <sch:let name="has_extend_thumbstick_dpad_down_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/thumbstick/dpad_down']"/>
            <sch:let name="has_extend_thumbstick_dpad_left_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/thumbstick/dpad_left']"/>
            <sch:let name="has_extend_thumbstick_dpad_right_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/thumbstick/dpad_right']"/>
            <sch:let name="has_extend_thumbstick_dpad_openxr_1_0" value="$has_extend_thumbstick_dpad_up_openxr_1_0 and $has_extend_thumbstick_dpad_down_openxr_1_0 and $has_extend_thumbstick_dpad_left_openxr_1_0 and $has_extend_thumbstick_dpad_right_openxr_1_0"/>

            <sch:let name="openxr_1_1_plus_dpad_extending_profile" value="//feature[@name='XR_VERSION_1_1']/require[@depends='XR_EXT_dpad_binding']/extend[@interaction_profile_path=$profile_name]"/>
            <sch:let name="has_extend_thumbstick_dpad_up_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_up']"/>
            <sch:let name="has_extend_thumbstick_dpad_down_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_down']"/>
            <sch:let name="has_extend_thumbstick_dpad_left_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_left']"/>
            <sch:let name="has_extend_thumbstick_dpad_right_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/thumbstick/dpad_right']"/>
            <sch:let name="has_extend_thumbstick_dpad_openxr_1_1" value="$has_extend_thumbstick_dpad_up_openxr_1_1 and $has_extend_thumbstick_dpad_down_openxr_1_1 and $has_extend_thumbstick_dpad_left_openxr_1_1 and $has_extend_thumbstick_dpad_right_openxr_1_1"/>

            <sch:assert test="$has_extend_thumbstick_dpad or $has_extend_thumbstick_dpad_openxr_1_0 or $has_extend_thumbstick_dpad_openxr_1_1">
                Interaction Profile '<sch:value-of select="$profile_name"/>' exposes thumbstick but is missing XR_EXT_dpad_binding thumbstick/dpad elements.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="dpad_binding trackpad for interaction profiles">
        <sch:rule context="interaction_profiles/interaction_profile[component[@subpath='/input/trackpad']]">
            <sch:let name="profile_name" value="@name"/>

            <sch:let name="other_ext_plus_dpad_extending_profile" value="//extensions/extension/require[@depends='XR_EXT_dpad_binding']/extend[@interaction_profile_path=$profile_name]"/>
            <sch:let name="has_extend_trackpad_dpad_up" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_up']"/>
            <sch:let name="has_extend_trackpad_dpad_down" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_down']"/>
            <sch:let name="has_extend_trackpad_dpad_left" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_left']"/>
            <sch:let name="has_extend_trackpad_dpad_right" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_right']"/>
            <sch:let name="has_extend_trackpad_dpad_center" value="$other_ext_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_center']"/>
            <sch:let name="has_extend_trackpad_dpad" value="$has_extend_trackpad_dpad_up and $has_extend_trackpad_dpad_down and $has_extend_trackpad_dpad_left and $has_extend_trackpad_dpad_right and $has_extend_trackpad_dpad_center"/>

            <sch:let name="dpad_binding_extending_profile" value="//extensions/extension[@name='XR_EXT_dpad_binding']/require/extend[@interaction_profile_path=$profile_name]"/>
            <sch:let name="has_extend_trackpad_dpad_up_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/trackpad/dpad_up']"/>
            <sch:let name="has_extend_trackpad_dpad_down_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/trackpad/dpad_down']"/>
            <sch:let name="has_extend_trackpad_dpad_left_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/trackpad/dpad_left']"/>
            <sch:let name="has_extend_trackpad_dpad_right_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/trackpad/dpad_right']"/>
            <sch:let name="has_extend_trackpad_dpad_center_openxr_1_0" value="$dpad_binding_extending_profile/component[@subpath='/input/trackpad/dpad_center']"/>
            <sch:let name="has_extend_trackpad_dpad_openxr_1_0" value="$has_extend_trackpad_dpad_up_openxr_1_0 and $has_extend_trackpad_dpad_down_openxr_1_0 and $has_extend_trackpad_dpad_left_openxr_1_0 and $has_extend_trackpad_dpad_right_openxr_1_0 and $has_extend_trackpad_dpad_center_openxr_1_0"/>

            <sch:let name="openxr_1_1_plus_dpad_extending_profile" value="//feature[@name='XR_VERSION_1_1']/require[@depends='XR_EXT_dpad_binding']/extend[@interaction_profile_path=$profile_name]"/>
            <sch:let name="has_extend_trackpad_dpad_up_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_up']"/>
            <sch:let name="has_extend_trackpad_dpad_down_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_down']"/>
            <sch:let name="has_extend_trackpad_dpad_left_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_left']"/>
            <sch:let name="has_extend_trackpad_dpad_right_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_right']"/>
            <sch:let name="has_extend_trackpad_dpad_center_openxr_1_1" value="$openxr_1_1_plus_dpad_extending_profile/component[@subpath='/input/trackpad/dpad_center']"/>
            <sch:let name="has_extend_trackpad_dpad_openxr_1_1" value="$has_extend_trackpad_dpad_up_openxr_1_1 and $has_extend_trackpad_dpad_down_openxr_1_1 and $has_extend_trackpad_dpad_left_openxr_1_1 and $has_extend_trackpad_dpad_right_openxr_1_1 and $has_extend_trackpad_dpad_center_openxr_1_1"/>

            <sch:assert test="$has_extend_trackpad_dpad or $has_extend_trackpad_dpad_openxr_1_0 or $has_extend_trackpad_dpad_openxr_1_1">
                Interaction Profile '<sch:value-of select="$profile_name"/>' exposes trackpad but is missing XR_EXT_dpad_binding trackpad/dpad elements.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Spatial Capabiility Features comment format">
        <!-- XrSpatialCapabilityFeature enum extensions -->
        <sch:rule context="extensions/extension/require/enum[starts-with(@extends, 'XrSpatialCapabilityFeature')]">
            <sch:let name="config_struct_phrase" value="'Corresponding config structure is slink:'"/>
            <sch:let name="no_config_struct_phrase" value="'does not require any configuration structure'"/>
            <sch:let name="has_config_struct" value="contains(@comment, $config_struct_phrase) or contains(@comment, $no_config_struct_phrase)"/>
            <sch:assert id="spatial_feature.comment.extends.no_config_struct" test="$has_config_struct">
                XrSpatialCapabilityFeature extension value's ('<sch:value-of select="@name"/>') comment must reference its config structure using the phrase '<sch:value-of select="$config_struct_phrase"/>' or mention '<sch:value-of select="$no_config_struct_phrase"/>'.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Spatial Component Types comment format">
        <sch:let name="no_list_or_data_struct_comment_regex" value="'.*There is no corresponding list or data structure for this component type.*'"/>

        <!-- XrSpatialComponentType enum -->
        <sch:rule context="enums[starts-with(@name, 'XrSpatialComponentType')]/enum">
            <sch:let name="has_list_struct" value="contains(@comment, 'Corresponding list structure is slink:') or matches(@comment, $no_list_or_data_struct_comment_regex)"/>
            <sch:assert test="$has_list_struct">
                XrSpatialComponentType extension value's ('<sch:value-of select="@name"/>') comment must reference its list structure using the phrase 'Corresponding list structure is slink:' or the phrase 'There is no corresponding list or data structure for this component type.'.
            </sch:assert>

            <sch:let name="data_struct_comment_regex" value="'.*Corresponding data structure is \w+:.*$'"/>
            <sch:assert test="matches(@comment, $data_struct_comment_regex) or matches(@comment, $no_list_or_data_struct_comment_regex)">
                XrSpatialComponentType value's ('<sch:value-of select="@name"/>') comment must reference its data structure using the phrase 'Corresponding data structure is slink|elink|basetype:' or the phrase 'There is no corresponding list or data structure for this component type.'.
            </sch:assert>
        </sch:rule>

        <!-- XrSpatialComponentType enum extensions -->
        <sch:rule context="extensions/extension/require/enum[starts-with(@extends, 'XrSpatialComponentType')]">
            <sch:let name="has_list_struct" value="contains(@comment, 'Corresponding list structure is slink:') or matches(@comment, $no_list_or_data_struct_comment_regex)"/>
            <sch:assert test="$has_list_struct">
                XrSpatialComponentType extension value's ('<sch:value-of select="@name"/>') comment must reference its list structure using the phrase 'Corresponding list structure is slink:' or the phrase 'There is no corresponding list or data structure for this component type.'.
            </sch:assert>

            <sch:let name="data_struct_comment_regex" value="'.*Corresponding data structure is \w+:.*$'"/>
            <sch:assert test="matches(@comment, $data_struct_comment_regex) or matches(@comment, $no_list_or_data_struct_comment_regex)">
                XrSpatialComponentType extension value's ('<sch:value-of select="@name"/>') comment must reference its data structure using the phrase 'Corresponding data structure is slink|elink|basetype:' or the phrase 'There is no corresponding list or data structure for this component type.'.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Command error and success code alphabetical ordering">
        <sch:rule context="command[@errorcodes]">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:let name="errorcodes" value="@errorcodes"/>
            <!-- replace needed to customize sort behavior -->
            <sch:let name="errorcodes_list" value="tokenize(replace($errorcodes,'_','~'), ',')"/>
            <sch:let name="sorted_errorcodes" value="replace(string-join(sort($errorcodes_list), ','),'~','_')"/>

            <sch:assert test="$errorcodes = $sorted_errorcodes">
                <sch:value-of select="$command_name"/>: errorcodes must be in alphabetical order.
                Expected: <sch:value-of select="$sorted_errorcodes"/>
                Got: <sch:value-of select="$errorcodes"/>
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Command success code alphabetical ordering">
        <sch:rule context="command[@successcodes]">
            <sch:let name="command_name" value="current()/proto/name/text()"/>
            <sch:let name="successcodes" value="@successcodes"/>
            <sch:let name="successcodes_list" value="tokenize($successcodes, ',')"/>

            <sch:assert test="$successcodes_list[1] = 'XR_SUCCESS'">
                <sch:value-of select="$command_name"/>: successcodes must list XR_SUCCESS first.
                Got: <sch:value-of select="$successcodes"/>
            </sch:assert>

            <!-- replace needed to customize sort behavior -->
            <sch:let name="successcodes_list_after" value="tokenize(replace($successcodes,'_','~'), ',')[position() > 1]"/>
            <sch:let name="unsorted_successcodes" value="replace(string-join($successcodes_list_after, ','),'~','_')"/>
            <sch:let name="sorted_successcodes" value="replace(string-join(sort($successcodes_list_after), ','),'~','_')"/>

            <sch:assert test="$unsorted_successcodes = $sorted_successcodes">
                <sch:value-of select="$command_name"/>: successcodes after XR_SUCCESS must be in alphabetical order.
                Expected: <sch:value-of select="$sorted_successcodes"/>
                Got: <sch:value-of select="$unsorted_successcodes"/>
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Spatial entities semantic label enum rules">
        <sch:rule context="enums[starts-with(@name, 'XrSpatial') and contains(@name, 'SemanticLabel')]">
            <sch:assert test="enum[contains(@name, 'UNCATEGORIZED')]">
                Spatial entities semantic label enum '<sch:value-of select="@name"/>' must contain a value that has 'UNCATEGORIZED' in it.
            </sch:assert>
        </sch:rule>

        <sch:rule context="extensions/extension/require/enum[starts-with(@extends, 'XrSpatial') and contains(@extends, 'SemanticLabel')]">
            <sch:assert test="false()">
                Extending spatial entities semantic label enumerations ('<sch:value-of select="@extends"/>') is not allowed. Create a new enumeration and spatial component type instead.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Enumerant comment requirements">
        <!-- Enum groups that have not yet migrated comments into xr.xml or are documented in adoc prose due to length/complexity -->
        <sch:let name="unmigrated_enum_types" value="(
            'XrBlendFactorFB',
            'XrBodyJointBD',
            'XrBodyJointFB',
            'XrBodyJointHTC',
            'XrBodyJointConfidenceHTC',
            'XrBodyJointSetHTC',
            'XrColorSpaceFB',
            'XrEnvironmentBlendMode',
            'XrEyeExpressionHTC',
            'XrFaceConfidenceFB',
            'XrFaceConfidence2FB',
            'XrFaceExpressionBD',
            'XrFaceExpressionFB',
            'XrFaceExpression2FB',
            'XrFaceTrackingVisemeMETA',
            'XrFacialBlendShapeML',
            'XrFormFactor',
            'XrFullBodyJointMETA',
            'XrHandForearmJointULTRALEAP',
            'XrHandJointEXT',
            'XrHandJointsMotionRangeEXT',
            'XrHandPoseTypeMSFT',
            'XrHandTrackingFrequencyHintMETA',
            'XrLipExpressionBD',
            'XrLipExpressionHTC',
            'XrMeshComputeLodMSFT',
            'XrPassthroughColorLutChannelsMETA',
            'XrReferenceSpaceType',
            'XrReprojectionModeMSFT',
            'XrSceneComponentTypeMSFT',
            'XrSceneComputeConsistencyMSFT',
            'XrSceneComputeFeatureMSFT',
            'XrSceneComputeStateMSFT',
            'XrSceneMarkerQRCodeSymbolTypeMSFT',
            'XrSceneMarkerTypeMSFT',
            'XrSceneObjectTypeMSFT',
            'XrScenePlaneAlignmentTypeMSFT',
            'XrSessionState',
            'XrSpatialGraphNodeTypeMSFT',
            'XrTrackableMarkerDictionaryANDROID',
            'XrViewConfigurationType'
        )"/>

        <sch:rule context="enums[@type='enum' or @type='bitmask']">
            <sch:let name="group" value="@name"/>
            <sch:let name="is_exception" value="$group = ('XrStructureType', 'XrObjectType', 'XrLoaderInterfaceStructs', $unmigrated_enum_types)"/>
            <sch:let name="members" value="enum | //require/enum[@extends = $group]"/>
            <sch:let name="exempt" value="$members[@alias or (ends-with(@name, '_UNKNOWN') and (@value = '0' or not(@value or @offset or @bitpos)))]"/>
            <sch:let name="documented" value="$members[@comment and normalize-space(@comment) != ''][not(@alias)]"/>
            <sch:let name="undocumented" value="$members[not(@comment) or normalize-space(@comment) = ''] except $exempt"/>

            <sch:assert id="enum.comment" test="if ($is_exception) then (not($documented) or not($undocumented)) else not($undocumented)">
                <sch:value-of select="if ($is_exception)
                    then concat($group, ' is partly documented, so genxr.py will omit its uncommented value(s) from the generated enum table. Add a comment attribute to: ', string-join($undocumented/@name, ', '))
                    else concat($group, ' has undocumented value(s): ', string-join($undocumented/@name, ', '))"/>
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="XrResult code sign">
        <sch:rule context="require/enum[@extends = 'XrResult' and @offset]">
            <sch:let name="is_error_name" value="starts-with(@name, 'XR_ERROR_')"/>
            <sch:let name="is_negative" value="@dir = '-'"/>

            <sch:let name="is_exception" value="@name = 'XR_ERROR_FACIAL_EXPRESSION_PERMISSION_DENIED_ML'"/>

            <sch:assert id="result.error_negative" test="not($is_error_name) or $is_negative or $is_exception">
                <sch:value-of select="@name"/> is an XR_ERROR_ code but has no dir="-", so it is generated as a positive XrResult and XR_SUCCEEDED() reports the failure as a success. Add dir="-".
            </sch:assert>

            <sch:assert id="result.success_nonnegative" test="$is_error_name or not($is_negative)">
                <sch:value-of select="@name"/> has dir="-", so it is generated as a negative XrResult and XR_FAILED() reports it as a failure, but it is not named XR_ERROR_. Drop dir="-" if it is a success code, or rename it XR_ERROR_... if it is not.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Enumerant declaration uniqueness">
        <!-- an enumerant name must be introduced exactly once in the whole registry -->
        <sch:rule context="/registry">
            <sch:let name="declarations" value="(//enums/enum | //feature/require/enum | //extensions/extension/require/enum)[@name][@value or @offset or @bitpos or @alias]"/>
            <sch:let name="names" value="$declarations/@name"/>
            <sch:assert id="enum.value" test="count($names) = count(distinct-values($names))">
                Enumerant(s) declared more than once: <sch:value-of select="string-join(distinct-values(for $n in $names return if (count($names[. = $n]) &gt; 1) then string($n) else ()), ', ')"/>. Enumerant names share a single C namespace, so each must be declared exactly once.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

    <sch:pattern name="Enumerant references inside types">
        <sch:rule context="types/type//enum[not(@name)]">
            <sch:let name="ref" value="normalize-space(.)"/>
            <sch:let name="type_name" value="ancestor::type[1]/@name"/>
            <sch:assert id="type.enum_ref" test="//enum[@name = $ref]">
                <sch:value-of select="$type_name"/> wraps <sch:value-of select="$ref"/> in &lt;enum&gt;, but no enumerant of that name is declared, so genxr.py reports "markEnumRequired: <sch:value-of select="$ref"/> IS NOT DEFINED". Either declare it under &lt;enums&gt;, or, if it is a &lt;type category="define"&gt; constant, drop the &lt;enum&gt; wrapper and write the array length as plain text.
            </sch:assert>
        </sch:rule>
    </sch:pattern>

</sch:schema>
