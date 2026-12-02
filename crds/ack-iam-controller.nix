# This file was generated with nixidy resource generator, do not edit.
{
  lib,
  options,
  config,
  ...
}:

with lib;

let
  hasAttrNotNull = attr: set: hasAttr attr set && set.${attr} != null;

  attrsToList =
    values:
    if values != null then
      sort (
        a: b:
        if (hasAttrNotNull "_priority" a && hasAttrNotNull "_priority" b) then
          a._priority < b._priority
        else
          false
      ) (mapAttrsToList (n: v: v) values)
    else
      values;

  getDefaults =
    resource: group: version: kind:
    catAttrs "default" (
      filter (
        default:
        (default.resource == null || default.resource == resource)
        && (default.group == null || default.group == group)
        && (default.version == null || default.version == version)
        && (default.kind == null || default.kind == kind)
      ) config.defaults
    );

  types = lib.types // rec {
    str = mkOptionType {
      name = "str";
      description = "string";
      check = isString;
      merge = mergeEqualOption;
    };

    # Either value of type `finalType` or `coercedType`, the latter is
    # converted to `finalType` using `coerceFunc`.
    coercedTo =
      coercedType: coerceFunc: finalType:
      mkOptionType rec {
        inherit (finalType) getSubOptions getSubModules;

        name = "coercedTo";
        description = "${finalType.description} or ${coercedType.description}";
        check = x: finalType.check x || coercedType.check x;
        merge =
          loc: defs:
          let
            coerceVal =
              val:
              if finalType.check val then
                val
              else
                let
                  coerced = coerceFunc val;
                in
                assert finalType.check coerced;
                coerced;

          in
          finalType.merge loc (map (def: def // { value = coerceVal def.value; }) defs);
        substSubModules = m: coercedTo coercedType coerceFunc (finalType.substSubModules m);
        typeMerge = t1: t2: null;
        functor = (defaultFunctor name) // {
          wrapped = finalType;
        };
      };

    # Numeric bounds.
    withMinimum =
      min: base:
      lib.types.addCheck base (x: x >= min)
      // {
        description = "${base.description} (minimum ${toString min})";
      };
    withMaximum =
      max: base:
      lib.types.addCheck base (x: x <= max)
      // {
        description = "${base.description} (maximum ${toString max})";
      };
    withExclusiveMinimum =
      min: base:
      lib.types.addCheck base (x: x > min)
      // {
        description = "${base.description} (exclusive minimum ${toString min})";
      };
    withExclusiveMaximum =
      max: base:
      lib.types.addCheck base (x: x < max)
      // {
        description = "${base.description} (exclusive maximum ${toString max})";
      };
    withMultipleOf =
      m: base:
      lib.types.addCheck base (x: mod x m == 0)
      // {
        description = "${base.description} (multiple of ${toString m})";
      };

    # String constraints.
    withMinLength =
      n: base:
      lib.types.addCheck base (x: stringLength x >= n)
      // {
        description = "${base.description} (min length ${toString n})";
      };
    withMaxLength =
      n: base:
      lib.types.addCheck base (x: stringLength x <= n)
      // {
        description = "${base.description} (max length ${toString n})";
      };
  };

  mkOptionDefault = mkOverride 1001;

  mergeValuesByKey =
    attrMergeKey: listMergeKeys: values:
    listToAttrs (
      imap0 (
        i: value:
        nameValuePair (
          if hasAttr attrMergeKey value then
            if isAttrs value.${attrMergeKey} then
              toString value.${attrMergeKey}.content
            else
              (toString value.${attrMergeKey})
          else
            # generate merge key for list elements if it's not present
            "__kubenix_list_merge_key_"
            + (concatStringsSep "" (
              map (
                key: if isAttrs value.${key} then toString value.${key}.content else (toString value.${key})
              ) listMergeKeys
            ))
        ) (value // { _priority = i; })
      ) values
    );

  submoduleOf =
    ref:
    types.submodule (
      { name, ... }: {
        options = definitions."${ref}".options or { };
        config = definitions."${ref}".config or { };
      }
    );

  globalSubmoduleOf =
    ref:
    types.submodule (
      { name, ... }: {
        options = config.definitions."${ref}".options or { };
        config = config.definitions."${ref}".config or { };
      }
    );

  submoduleWithMergeOf =
    ref: mergeKey:
    types.submodule (
      { name, ... }:
      let
        convertName =
          name: if definitions."${ref}".options.${mergeKey}.type == types.int then toInt name else name;
      in
      {
        options = definitions."${ref}".options // {
          # position in original array
          _priority = mkOption {
            type = types.nullOr types.int;
            default = null;
            internal = true;
          };
        };
        config = definitions."${ref}".config // {
          ${mergeKey} = mkOverride 1002 (
            # use name as mergeKey only if it is not coming from mergeValuesByKey
            if (!hasPrefix "__kubenix_list_merge_key_" name) then convertName name else null
          );
        };
      }
    );

  submoduleForDefinition =
    ref: resource: kind: group: version:
    let
      apiVersion = if group == "core" then version else "${group}/${version}";
    in
    types.submodule (
      { name, ... }: {
        inherit (definitions."${ref}") options;

        imports = getDefaults resource group version kind;
        config = mkMerge [
          definitions."${ref}".config
          {
            kind = mkOptionDefault kind;
            apiVersion = mkOptionDefault apiVersion;

            # metdata.name cannot use option default, due deep config
            metadata.name = mkOptionDefault name;
          }
        ];
      }
    );

  coerceAttrsOfSubmodulesToListByKey =
    ref: attrMergeKey: listMergeKeys:
    (types.coercedTo (types.listOf (submoduleOf ref)) (mergeValuesByKey attrMergeKey listMergeKeys) (
      types.attrsOf (submoduleWithMergeOf ref attrMergeKey)
    ));

  definitions = {
    "iam.services.k8s.aws.v1alpha1.Group" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "GroupSpec defines the desired state of Group.\n\nContains information about an IAM group entity.\n\nThis data type is used as a response element in the following operations:\n\n  - CreateGroup (https://docs.aws.amazon.com/IAM/latest/APIReference/API_CreateGroup.html)\n\n  - GetGroup (https://docs.aws.amazon.com/IAM/latest/APIReference/API_GetGroup.html)\n\n  - ListGroups (https://docs.aws.amazon.com/IAM/latest/APIReference/API_ListGroups.html)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.GroupSpec"));
        };
        "status" = mkOption {
          description = "GroupStatus defines the observed state of Group";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.GroupStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.GroupSpec" = {

      options = {
        "inlinePolicies" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "name" = mkOption {
          description = "The name of the group to create. Do not include the path in this value.\n\nIAM user, group, role, and policy names must be unique within the account.\nNames are not distinguished by case. For example, you cannot create resources\nnamed both \"MyResource\" and \"myresource\".\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = types.str;
        };
        "path" = mkOption {
          description = "The path to the group. For more information about paths, see IAM identifiers\n(https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nThis parameter is optional. If it is not included, it defaults to a slash\n(/).\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of either a forward slash (/) by itself\nor a string that must begin and end with forward slashes. In addition, it\ncan contain any ASCII character from the ! (\\u0021) through the DEL character\n(\\u007F), including most punctuation characters, digits, and upper and lowercased\nletters.\n\nRegex Pattern: `^(\\u002F)|(\\u002F[\\u0021-\\u007E]+\\u002F)$`";
          type = (types.nullOr types.str);
        };
        "policies" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "policyRefs" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.GroupSpecPolicyRefs"))
          );
        };
      };

      config = {
        "inlinePolicies" = mkOverride 1002 null;
        "path" = mkOverride 1002 null;
        "policies" = mkOverride 1002 null;
        "policyRefs" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.GroupSpecPolicyRefs" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.GroupSpecPolicyRefsFrom"));
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.GroupSpecPolicyRefsFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.GroupStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.GroupStatusAckResourceMetadata"));
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.GroupStatusConditions"))
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the group was created.";
          type = (types.nullOr types.str);
        };
        "groupID" = mkOption {
          description = "The stable and unique string identifying the group. For more information\nabout IDs, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "groupID" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.GroupStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.GroupStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfile" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "InstanceProfileSpec defines the desired state of InstanceProfile.\n\nContains information about an instance profile.\n\nThis data type is used as a response element in the following operations:\n\n  - CreateInstanceProfile (https://docs.aws.amazon.com/IAM/latest/APIReference/API_CreateInstanceProfile.html)\n\n  - GetInstanceProfile (https://docs.aws.amazon.com/IAM/latest/APIReference/API_GetInstanceProfile.html)\n\n  - ListInstanceProfiles (https://docs.aws.amazon.com/IAM/latest/APIReference/API_ListInstanceProfiles.html)\n\n  - ListInstanceProfilesForRole (https://docs.aws.amazon.com/IAM/latest/APIReference/API_ListInstanceProfilesForRole.html)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileSpec"));
        };
        "status" = mkOption {
          description = "InstanceProfileStatus defines the observed state of InstanceProfile";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileSpec" = {

      options = {
        "name" = mkOption {
          description = "The name of the instance profile to create.\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of upper and lowercase alphanumeric characters\nwith no spaces. You can also include any of the following characters: _+=,.@-\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = types.str;
        };
        "path" = mkOption {
          description = "The path to the instance profile. For more information about paths, see IAM\nIdentifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nThis parameter is optional. If it is not included, it defaults to a slash\n(/).\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of either a forward slash (/) by itself\nor a string that must begin and end with forward slashes. In addition, it\ncan contain any ASCII character from the ! (\\u0021) through the DEL character\n(\\u007F), including most punctuation characters, digits, and upper and lowercased\nletters.\n\nRegex Pattern: `^(\\u002F)|(\\u002F[\\u0021-\\u007E]+\\u002F)$`";
          type = (types.nullOr types.str);
        };
        "role" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "roleRef" = mkOption {
          description = "AWSResourceReferenceWrapper provides a wrapper around *AWSResourceReference\ntype to provide more user friendly syntax for references using 'from' field\nEx:\nAPIIDRef:\n\n\tfrom:\n\t  name: my-api";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileSpecRoleRef"));
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the newly created IAM instance\nprofile. Each tag consists of a key name and an associated value. For more\ninformation about tagging, see Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileSpecTags"))
          );
        };
      };

      config = {
        "path" = mkOverride 1002 null;
        "role" = mkOverride 1002 null;
        "roleRef" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileSpecRoleRef" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileSpecRoleRefFrom"));
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileSpecRoleRefFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileSpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (
            types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileStatusAckResourceMetadata")
          );
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.InstanceProfileStatusConditions")
            )
          );
        };
        "createDate" = mkOption {
          description = "The date when the instance profile was created.";
          type = (types.nullOr types.str);
        };
        "instanceProfileID" = mkOption {
          description = "The stable and unique string identifying the instance profile. For more information\nabout IDs, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "instanceProfileID" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.InstanceProfileStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.OpenIDConnectProvider" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "OpenIDConnectProviderSpec defines the desired state of OpenIDConnectProvider.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderSpec"));
        };
        "status" = mkOption {
          description = "OpenIDConnectProviderStatus defines the observed state of OpenIDConnectProvider";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderSpec" = {

      options = {
        "clientIDs" = mkOption {
          description = "Provides a list of client IDs, also known as audiences. When a mobile or\nweb app registers with an OpenID Connect provider, they establish a value\nthat identifies the application. This is the value that's sent as the client_id\nparameter on OAuth requests.\n\nYou can register multiple client IDs with the same provider. For example,\nyou might have multiple applications that use the same OIDC provider. You\ncannot register more than 100 client IDs with a single IAM OIDC provider.\n\nThere is no defined format for a client ID. The CreateOpenIDConnectProviderRequest\noperation accepts client IDs up to 255 characters long.";
          type = (types.nullOr (types.listOf types.str));
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the new IAM OpenID Connect (OIDC)\nprovider. Each tag consists of a key name and an associated value. For more\ninformation about tagging, see Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderSpecTags")
            )
          );
        };
        "thumbprints" = mkOption {
          description = "A list of server certificate thumbprints for the OpenID Connect (OIDC) identity\nprovider's server certificates. Typically this list includes only one entry.\nHowever, IAM lets you have up to five thumbprints for an OIDC provider. This\nlets you maintain multiple thumbprints if the identity provider is rotating\ncertificates.\n\nThis parameter is optional. If it is not included, IAM will retrieve and\nuse the top intermediate certificate authority (CA) thumbprint of the OpenID\nConnect identity provider server certificate.\n\nThe server certificate thumbprint is the hex-encoded SHA-1 hash value of\nthe X.509 certificate used by the domain where the OpenID Connect provider\nmakes its keys available. It is always a 40-character string.\n\nFor example, assume that the OIDC provider is server.example.com and the\nprovider stores its keys at https://keys.server.example.com/openid-connect.\nIn that case, the thumbprint string would be the hex-encoded SHA-1 hash value\nof the certificate used by https://keys.server.example.com.\n\nFor more information about obtaining the OIDC provider thumbprint, see Obtaining\nthe thumbprint for an OpenID Connect provider (https://docs.aws.amazon.com/IAM/latest/UserGuide/identity-providers-oidc-obtain-thumbprint.html)\nin the IAM user Guide.\n\nIf your OIDC provider's discovery endpoint and JWKS endpoint (jwks_uri) use\ndifferent certificates or hosts, include the thumbprints for both endpoints\nin this list.";
          type = (types.nullOr (types.listOf types.str));
        };
        "url" = mkOption {
          description = "The URL of the identity provider. The URL must begin with https:// and should\ncorrespond to the iss claim in the provider's OpenID Connect ID tokens. Per\nthe OIDC standard, path components are allowed but query parameters are not.\nTypically the URL consists of only a hostname, like https://server.example.org\nor https://example.com. The URL should not contain a port number.\n\nYou cannot register the same provider multiple times in a single Amazon Web\nServices account. If you try to submit a URL that has already been used for\nan OpenID Connect provider in the Amazon Web Services account, you will get\nan error.";
          type = types.str;
        };
      };

      config = {
        "clientIDs" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
        "thumbprints" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderSpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderStatusAckResourceMetadata"
            )
          );
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderStatusConditions")
            )
          );
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.OpenIDConnectProviderStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.Policy" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "PolicySpec defines the desired state of Policy.\n\nContains information about a managed policy.\n\nThis data type is used as a response element in the CreatePolicy (https://docs.aws.amazon.com/IAM/latest/APIReference/API_CreatePolicy.html),\nGetPolicy (https://docs.aws.amazon.com/IAM/latest/APIReference/API_GetPolicy.html),\nand ListPolicies (https://docs.aws.amazon.com/IAM/latest/APIReference/API_ListPolicies.html)\noperations.\n\nFor more information about managed policies, refer to Managed policies and\ninline policies (https://docs.aws.amazon.com/IAM/latest/UserGuide/policies-managed-vs-inline.html)\nin the IAM User Guide.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.PolicySpec"));
        };
        "status" = mkOption {
          description = "PolicyStatus defines the observed state of Policy";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.PolicyStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.PolicySpec" = {

      options = {
        "description" = mkOption {
          description = "A friendly description of the policy.\n\nTypically used to store information about the permissions defined in the\npolicy. For example, \"Grants access to production DynamoDB tables.\"\n\nThe policy description is immutable. After a value is assigned, it cannot\nbe changed.";
          type = (types.nullOr types.str);
        };
        "name" = mkOption {
          description = "The friendly name of the policy.\n\nIAM user, group, role, and policy names must be unique within the account.\nNames are not distinguished by case. For example, you cannot create resources\nnamed both \"MyResource\" and \"myresource\".\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = types.str;
        };
        "path" = mkOption {
          description = "The path for the policy.\n\nFor more information about paths, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nThis parameter is optional. If it is not included, it defaults to a slash\n(/).\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of either a forward slash (/) by itself\nor a string that must begin and end with forward slashes. In addition, it\ncan contain any ASCII character from the ! (\\u0021) through the DEL character\n(\\u007F), including most punctuation characters, digits, and upper and lowercased\nletters.\n\nYou cannot use an asterisk (*) in the path name.\n\nRegex Pattern: `^((/[A-Za-z0-9\\.,\\+@=_-]+)*)/$`";
          type = (types.nullOr types.str);
        };
        "policyDocument" = mkOption {
          description = "The JSON policy document that you want to use as the content for the new\npolicy.\n\nYou must provide policies in JSON format in IAM. However, for CloudFormation\ntemplates formatted in YAML, you can provide the policy in JSON or YAML format.\nCloudFormation always converts a YAML policy to JSON format before submitting\nit to IAM.\n\nThe maximum length of the policy document that you can pass in this operation,\nincluding whitespace, is listed below. To view the maximum character counts\nof a managed policy with no whitespaces, see IAM and STS character quotas\n(https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html#reference_iam-quotas-entity-length).\n\nTo learn more about JSON policy grammar, see Grammar of the IAM JSON policy\nlanguage (https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_grammar.html)\nin the IAM User Guide.\n\nThe regex pattern (http://wikipedia.org/wiki/regex) used to validate this\nparameter is a string of characters consisting of the following:\n\n   * Any printable ASCII character ranging from the space character (\\u0020)\n   through the end of the ASCII character range\n\n   * The printable characters in the Basic Latin and Latin-1 Supplement character\n   set (through \\u00FF)\n\n   * The special characters tab (\\u0009), line feed (\\u000A), and carriage\n   return (\\u000D)\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u00FF]+$`";
          type = types.str;
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the new IAM customer managed policy.\nEach tag consists of a key name and an associated value. For more information\nabout tagging, see Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.PolicySpecTags")));
        };
      };

      config = {
        "description" = mkOverride 1002 null;
        "path" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.PolicySpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.PolicyStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.PolicyStatusAckResourceMetadata"));
        };
        "attachmentCount" = mkOption {
          description = "The number of entities (users, groups, and roles) that the policy is attached\nto.";
          type = (types.nullOr types.int);
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.PolicyStatusConditions"))
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the policy was created.";
          type = (types.nullOr types.str);
        };
        "defaultVersionID" = mkOption {
          description = "The identifier for the version of the policy that is set as the default version.\n\nRegex Pattern: `^v[1-9][0-9]*(\\.[A-Za-z0-9-]*)?$`";
          type = (types.nullOr types.str);
        };
        "isAttachable" = mkOption {
          description = "Specifies whether the policy can be attached to an IAM user, group, or role.";
          type = (types.nullOr types.bool);
        };
        "permissionsBoundaryUsageCount" = mkOption {
          description = "The number of entities (users and roles) for which the policy is used to\nset the permissions boundary.\n\nFor more information about permissions boundaries, see Permissions boundaries\nfor IAM identities (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html)\nin the IAM User Guide.";
          type = (types.nullOr types.int);
        };
        "policyID" = mkOption {
          description = "The stable and unique string identifying the policy.\n\nFor more information about IDs, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
        "updateDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the policy was last updated.\n\nWhen a policy has only one version, this field contains the date and time\nwhen the policy was created. When a policy has more than one version, this\nfield contains the date and time when the most recent policy version was\ncreated.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "attachmentCount" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "defaultVersionID" = mkOverride 1002 null;
        "isAttachable" = mkOverride 1002 null;
        "permissionsBoundaryUsageCount" = mkOverride 1002 null;
        "policyID" = mkOverride 1002 null;
        "updateDate" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.PolicyStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.PolicyStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.Role" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "RoleSpec defines the desired state of Role.\n\nContains information about an IAM role. This structure is returned as a response\nelement in several API operations that interact with roles.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleSpec"));
        };
        "status" = mkOption {
          description = "RoleStatus defines the observed state of Role";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleSpec" = {

      options = {
        "assumeRolePolicyDocument" = mkOption {
          description = "The trust relationship policy document that grants an entity permission to\nassume the role.\n\nIn IAM, you must provide a JSON policy that has been converted to a string.\nHowever, for CloudFormation templates formatted in YAML, you can provide\nthe policy in JSON or YAML format. CloudFormation always converts a YAML\npolicy to JSON format before submitting it to IAM.\n\nThe regex pattern (http://wikipedia.org/wiki/regex) used to validate this\nparameter is a string of characters consisting of the following:\n\n   * Any printable ASCII character ranging from the space character (\\u0020)\n   through the end of the ASCII character range\n\n   * The printable characters in the Basic Latin and Latin-1 Supplement character\n   set (through \\u00FF)\n\n   * The special characters tab (\\u0009), line feed (\\u000A), and carriage\n   return (\\u000D)\n\nUpon success, the response includes the same trust policy in JSON format.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u00FF]+$`";
          type = types.str;
        };
        "description" = mkOption {
          description = "A description of the role.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u007E\\u00A1-\\u00FF]*$`";
          type = (types.nullOr types.str);
        };
        "inlinePolicies" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "maxSessionDuration" = mkOption {
          description = "The maximum session duration (in seconds) that you want to set for the specified\nrole. If you do not specify a value for this setting, the default value of\none hour is applied. This setting can have a value from 1 hour to 12 hours.\n\nAnyone who assumes the role from the CLI or API can use the DurationSeconds\nAPI parameter or the duration-seconds CLI parameter to request a longer session.\nThe MaxSessionDuration setting determines the maximum duration that can be\nrequested using the DurationSeconds parameter. If users don't specify a value\nfor the DurationSeconds parameter, their security credentials are valid for\none hour by default. This applies when you use the AssumeRole* API operations\nor the assume-role* CLI operations but does not apply when you use those\noperations to create a console URL. For more information, see Using IAM roles\n(https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_use.html) in the\nIAM User Guide.";
          type = (types.nullOr types.int);
        };
        "name" = mkOption {
          description = "The name of the role to create.\n\nIAM user, group, role, and policy names must be unique within the account.\nNames are not distinguished by case. For example, you cannot create resources\nnamed both \"MyResource\" and \"myresource\".\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of upper and lowercase alphanumeric characters\nwith no spaces. You can also include any of the following characters: _+=,.@-\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = types.str;
        };
        "path" = mkOption {
          description = "The path to the role. For more information about paths, see IAM Identifiers\n(https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nThis parameter is optional. If it is not included, it defaults to a slash\n(/).\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of either a forward slash (/) by itself\nor a string that must begin and end with forward slashes. In addition, it\ncan contain any ASCII character from the ! (\\u0021) through the DEL character\n(\\u007F), including most punctuation characters, digits, and upper and lowercased\nletters.\n\nRegex Pattern: `^(\\u002F)|(\\u002F[\\u0021-\\u007E]+\\u002F)$`";
          type = (types.nullOr types.str);
        };
        "permissionsBoundary" = mkOption {
          description = "The ARN of the managed policy that is used to set the permissions boundary\nfor the role.\n\nA permissions boundary policy defines the maximum permissions that identity-based\npolicies can grant to an entity, but does not grant permissions. Permissions\nboundaries do not define the maximum permissions that a resource-based policy\ncan grant to an entity. To learn more, see Permissions boundaries for IAM\nentities (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html)\nin the IAM User Guide.\n\nFor more information about policy types, see Policy types (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies.html#access_policy-types)\nin the IAM User Guide.";
          type = (types.nullOr types.str);
        };
        "permissionsBoundaryRef" = mkOption {
          description = "AWSResourceReferenceWrapper provides a wrapper around *AWSResourceReference\ntype to provide more user friendly syntax for references using 'from' field\nEx:\nAPIIDRef:\n\n\tfrom:\n\t  name: my-api";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleSpecPermissionsBoundaryRef"));
        };
        "policies" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "policyRefs" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleSpecPolicyRefs"))
          );
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the new role. Each tag consists\nof a key name and an associated value. For more information about tagging,\nsee Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleSpecTags")));
        };
      };

      config = {
        "description" = mkOverride 1002 null;
        "inlinePolicies" = mkOverride 1002 null;
        "maxSessionDuration" = mkOverride 1002 null;
        "path" = mkOverride 1002 null;
        "permissionsBoundary" = mkOverride 1002 null;
        "permissionsBoundaryRef" = mkOverride 1002 null;
        "policies" = mkOverride 1002 null;
        "policyRefs" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleSpecPermissionsBoundaryRef" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (
            types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleSpecPermissionsBoundaryRefFrom")
          );
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleSpecPermissionsBoundaryRefFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleSpecPolicyRefs" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleSpecPolicyRefsFrom"));
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleSpecPolicyRefsFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleSpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleStatusAckResourceMetadata"));
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleStatusConditions"))
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the role was created.";
          type = (types.nullOr types.str);
        };
        "roleID" = mkOption {
          description = "The stable and unique string identifying the role. For more information about\nIDs, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
        "roleLastUsed" = mkOption {
          description = "Contains information about the last time that an IAM role was used. This\nincludes the date and time and the Region in which the role was last used.\nActivity is only reported for the trailing 400 days. This period can be shorter\nif your Region began supporting these features within the last year. The\nrole might have been used more than 400 days ago. For more information, see\nRegions where data is tracked (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_access-advisor.html#access-advisor_tracking-period)\nin the IAM user Guide.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.RoleStatusRoleLastUsed"));
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "roleID" = mkOverride 1002 null;
        "roleLastUsed" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.RoleStatusRoleLastUsed" = {

      options = {
        "lastUsedDate" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "lastUsedDate" = mkOverride 1002 null;
        "region" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRole" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "ServiceLinkedRoleSpec defines the desired state of ServiceLinkedRole.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleSpec"));
        };
        "status" = mkOption {
          description = "ServiceLinkedRoleStatus defines the observed state of ServiceLinkedRole";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleSpec" = {

      options = {
        "awsServiceName" = mkOption {
          description = "The service principal for the Amazon Web Services service to which this role\nis attached. You use a string similar to a URL but without the http:// in\nfront. For example: elasticbeanstalk.amazonaws.com.\n\nService principals are unique and case-sensitive. To find the exact service\nprincipal for your service-linked role, see Amazon Web Services services\nthat work with IAM (https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_aws-services-that-work-with-iam.html)\nin the IAM User Guide. Look for the services that have Yes in the Service-Linked\nRole column. Choose the Yes link to view the service-linked role documentation\nfor that service.\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = types.str;
        };
        "customSuffix" = mkOption {
          description = "A string that you provide, which is combined with the service-provided prefix\nto form the complete role name. If you make multiple requests for the same\nservice, then you must supply a different CustomSuffix for each request.\nOtherwise the request fails with a duplicate role name error. For example,\nyou could add -1 or -debug to the suffix.\n\nSome services do not support the CustomSuffix parameter. If you provide an\noptional suffix and the operation fails, try the operation again without\nthe suffix.\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = (types.nullOr types.str);
        };
        "description" = mkOption {
          description = "The description of the role.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u007E\\u00A1-\\u00FF]*$`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "customSuffix" = mkOverride 1002 null;
        "description" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusAckResourceMetadata"
            )
          );
        };
        "assumeRolePolicyDocument" = mkOption {
          description = "The policy that grants an entity permission to assume the role.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u00FF]+$`";
          type = (types.nullOr types.str);
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusConditions")
            )
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the role was created.";
          type = (types.nullOr types.str);
        };
        "maxSessionDuration" = mkOption {
          description = "The maximum session duration (in seconds) for the specified role. Anyone\nwho uses the CLI, or API to assume the role can specify the duration using\nthe optional DurationSeconds API parameter or duration-seconds CLI parameter.";
          type = (types.nullOr types.int);
        };
        "path" = mkOption {
          description = "The path to the role. For more information about paths, see IAM identifiers\n(https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^(\\u002F)|(\\u002F[\\u0021-\\u007E]+\\u002F)$`";
          type = (types.nullOr types.str);
        };
        "permissionsBoundary" = mkOption {
          description = "The ARN of the policy used to set the permissions boundary for the role.\n\nFor more information about permissions boundaries, see Permissions boundaries\nfor IAM identities (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html)\nin the IAM User Guide.";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusPermissionsBoundary"
            )
          );
        };
        "roleID" = mkOption {
          description = "The stable and unique string identifying the role. For more information about\nIDs, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
        "roleLastUsed" = mkOption {
          description = "Contains information about the last time that an IAM role was used. This\nincludes the date and time and the Region in which the role was last used.\nActivity is only reported for the trailing 400 days. This period can be shorter\nif your Region began supporting these features within the last year. The\nrole might have been used more than 400 days ago. For more information, see\nRegions where data is tracked (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_access-advisor.html#access-advisor_tracking-period)\nin the IAM user Guide.";
          type = (
            types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusRoleLastUsed")
          );
        };
        "roleName" = mkOption {
          description = "The friendly name that identifies the role.\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "A list of tags that are attached to the role. For more information about\ntagging, see Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusTags")
            )
          );
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "assumeRolePolicyDocument" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "maxSessionDuration" = mkOverride 1002 null;
        "path" = mkOverride 1002 null;
        "permissionsBoundary" = mkOverride 1002 null;
        "roleID" = mkOverride 1002 null;
        "roleLastUsed" = mkOverride 1002 null;
        "roleName" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusPermissionsBoundary" = {

      options = {
        "permissionsBoundaryARN" = mkOption {
          description = "The Amazon Resource Name (ARN). ARNs are unique identifiers for Amazon Web\nServices resources.\n\nFor more information about ARNs, go to Amazon Resource Names (ARNs) (https://docs.aws.amazon.com/general/latest/gr/aws-arns-and-namespaces.html)\nin the Amazon Web Services General Reference.";
          type = (types.nullOr types.str);
        };
        "permissionsBoundaryType" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "permissionsBoundaryARN" = mkOverride 1002 null;
        "permissionsBoundaryType" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusRoleLastUsed" = {

      options = {
        "lastUsedDate" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "lastUsedDate" = mkOverride 1002 null;
        "region" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.ServiceLinkedRoleStatusTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.User" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "UserSpec defines the desired state of User.\n\nContains information about an IAM user entity.\n\nThis data type is used as a response element in the following operations:\n\n  - CreateUser (https://docs.aws.amazon.com/IAM/latest/APIReference/API_CreateUser.html)\n\n  - GetUser (https://docs.aws.amazon.com/IAM/latest/APIReference/API_GetUser.html)\n\n  - ListUsers (https://docs.aws.amazon.com/IAM/latest/APIReference/API_ListUsers.html)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.UserSpec"));
        };
        "status" = mkOption {
          description = "UserStatus defines the observed state of User";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.UserStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserSpec" = {

      options = {
        "inlinePolicies" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "name" = mkOption {
          description = "The name of the user to create.\n\nIAM user, group, role, and policy names must be unique within the account.\nNames are not distinguished by case. For example, you cannot create resources\nnamed both \"MyResource\" and \"myresource\".\n\nRegex Pattern: `^[\\w+=,.@-]+$`";
          type = types.str;
        };
        "path" = mkOption {
          description = "The path for the user name. For more information about paths, see IAM identifiers\n(https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nThis parameter is optional. If it is not included, it defaults to a slash\n(/).\n\nThis parameter allows (through its regex pattern (http://wikipedia.org/wiki/regex))\na string of characters consisting of either a forward slash (/) by itself\nor a string that must begin and end with forward slashes. In addition, it\ncan contain any ASCII character from the ! (\\u0021) through the DEL character\n(\\u007F), including most punctuation characters, digits, and upper and lowercased\nletters.\n\nRegex Pattern: `^(\\u002F)|(\\u002F[\\u0021-\\u007E]+\\u002F)$`";
          type = (types.nullOr types.str);
        };
        "permissionsBoundary" = mkOption {
          description = "The ARN of the managed policy that is used to set the permissions boundary\nfor the user.\n\nA permissions boundary policy defines the maximum permissions that identity-based\npolicies can grant to an entity, but does not grant permissions. Permissions\nboundaries do not define the maximum permissions that a resource-based policy\ncan grant to an entity. To learn more, see Permissions boundaries for IAM\nentities (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html)\nin the IAM User Guide.\n\nFor more information about policy types, see Policy types (https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies.html#access_policy-types)\nin the IAM User Guide.";
          type = (types.nullOr types.str);
        };
        "permissionsBoundaryRef" = mkOption {
          description = "AWSResourceReferenceWrapper provides a wrapper around *AWSResourceReference\ntype to provide more user friendly syntax for references using 'from' field\nEx:\nAPIIDRef:\n\n\tfrom:\n\t  name: my-api";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.UserSpecPermissionsBoundaryRef"));
        };
        "policies" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "policyRefs" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.UserSpecPolicyRefs"))
          );
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the new user. Each tag consists\nof a key name and an associated value. For more information about tagging,\nsee Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.UserSpecTags")));
        };
      };

      config = {
        "inlinePolicies" = mkOverride 1002 null;
        "path" = mkOverride 1002 null;
        "permissionsBoundary" = mkOverride 1002 null;
        "permissionsBoundaryRef" = mkOverride 1002 null;
        "policies" = mkOverride 1002 null;
        "policyRefs" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserSpecPermissionsBoundaryRef" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (
            types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.UserSpecPermissionsBoundaryRefFrom")
          );
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserSpecPermissionsBoundaryRefFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserSpecPolicyRefs" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.UserSpecPolicyRefsFrom"));
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserSpecPolicyRefsFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserSpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.UserStatusAckResourceMetadata"));
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.UserStatusConditions"))
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the user was created.";
          type = (types.nullOr types.str);
        };
        "passwordLastUsed" = mkOption {
          description = "The date and time, in ISO 8601 date-time format (http://www.iso.org/iso/iso8601),\nwhen the user's password was last used to sign in to an Amazon Web Services\nwebsite. For a list of Amazon Web Services websites that capture a user's\nlast sign-in time, see the Credential reports (https://docs.aws.amazon.com/IAM/latest/UserGuide/credential-reports.html)\ntopic in the IAM User Guide. If a password is used more than once in a five-minute\nspan, only the first use is returned in this field. If the field is null\n(no value), then it indicates that they never signed in with a password.\nThis can be because:\n\n   * The user never had a password.\n\n   * A password exists but has not been used since IAM started tracking this\n   information on October 20, 2014.\n\nA null value does not mean that the user never had a password. Also, if the\nuser does not currently have a password but had one in the past, then this\nfield contains the date and time the most recent password was used.\n\nThis value is returned only in the GetUser (https://docs.aws.amazon.com/IAM/latest/APIReference/API_GetUser.html)\nand ListUsers (https://docs.aws.amazon.com/IAM/latest/APIReference/API_ListUsers.html)\noperations.";
          type = (types.nullOr types.str);
        };
        "userID" = mkOption {
          description = "The stable and unique string identifying the user. For more information about\nIDs, see IAM identifiers (https://docs.aws.amazon.com/IAM/latest/UserGuide/Using_Identifiers.html)\nin the IAM User Guide.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "passwordLastUsed" = mkOverride 1002 null;
        "userID" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.UserStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProvider" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "WorkloadIdentityProviderSpec defines the desired state of WorkloadIdentityProvider.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpec"));
        };
        "status" = mkOption {
          description = "WorkloadIdentityProviderStatus defines the observed state of WorkloadIdentityProvider";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpec" = {

      options = {
        "description" = mkOption {
          description = "A description of the provider. If you omit it, the provider carries no description\nand responses omit the Description element.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u007E\\u00A1-\\u00FF]*$`";
          type = (types.nullOr types.str);
        };
        "domain" = mkOption {
          description = "The domain that roots the identifiers minted under the provider. Use lowercase\ncharacters only.\n\nThis parameter is required when Scheme is SPIFFE, because the domain is the\nnaming root rendered into every identifier. Do not include it when Scheme\nis NONE.\n\nRegex Pattern: `^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?){0,31}$`";
          type = (types.nullOr types.str);
        };
        "name" = mkOption {
          description = "The friendly name of the provider to create. The name must be unique within\nthe collection the provider is created in, and it becomes the resource name\nsegment of the provider's ARN.\n\nRegex Pattern: `^[A-Za-z0-9_.-]+$`";
          type = types.str;
        };
        "outboundSignerConfig" = mkOption {
          description = "Custom ACK type for WorkloadIdentityOutboundSignerConfig";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfig"
            )
          );
        };
        "policyDocument" = mkOption {
          description = "The resource policy to attach, written whole.\n\nApplication-level quotas can bind sooner than the length constraint shown\nhere, in which case the request returns LimitExceededException.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u00FF]+$`";
          type = (types.nullOr types.str);
        };
        "resourceScope" = mkOption {
          description = "The scope the provider is created at, which is fixed at creation. ACCOUNT\ncreates the provider in your account and ORGANIZATION creates it in your\norganization. If you do not include this parameter, it defaults to ACCOUNT.";
          type = (types.nullOr types.str);
        };
        "scheme" = mkOption {
          description = "The naming scheme of the identifiers minted under the provider.\n\n   * SPIFFE – Renders the identifier in the form defined by SPIFFE (Secure\n   Production Identity Framework For Everyone), an open standard for workload\n   identity, rooted at the provider's WorkloadIdentityDomain.\n\n   * NONE – Renders the path alone, with neither the spiffe:// prefix nor\n   the domain.";
          type = types.str;
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the new provider. Each tag consists\nof a key name and an associated value. Both members of a tag are required.\nTag keys are case sensitive, and two tag keys that differ only in case are\nrejected with InvalidInputException. For more information about tagging,\nsee Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecTags")
            )
          );
        };
      };

      config = {
        "description" = mkOverride 1002 null;
        "domain" = mkOverride 1002 null;
        "outboundSignerConfig" = mkOverride 1002 null;
        "policyDocument" = mkOverride 1002 null;
        "resourceScope" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfig" = {

      options = {
        "x509" = mkOption {
          description = "X.509 outbound signers. When neither enabled nor signers is set,\nthe controller leaves the provider's X.509 signers alone.";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509"
            )
          );
        };
      };

      config = {
        "x509" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509" = {

      options = {
        "enabled" = mkOption {
          description = "Enables or disables X.509 signing for every slot at once. Unset\nmeans enabled when signers is set.";
          type = (types.nullOr types.bool);
        };
        "signers" = mkOption {
          description = "AWS Private CA certificate authorities that sign X.509 credentials,\nat most one per key algorithm. Name each CA by\ncertificateAuthorityID (with accountID, which defaults to the\nprovider's account), by certificateAuthorityARN, or by\ncertificateAuthorityRef to an ACK CertificateAuthority. The\ncontroller reads each CA's key algorithm from AWS Private CA.\nIAM stores only the account and CA ID, so the region in\ncertificateAuthorityARN is used only to describe the CA. An ARN\noutside IAM's signing region works only for a replica of a CA in\nthat region.\nUnset leaves the attached signers as they are, and enabled only\nturns signing off or on. An empty list removes every signer.\nRemoving a CA that is signing requires enabled to be false,\nbecause IAM stops every X.509 slot to remove one.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509Signers"
              )
            )
          );
        };
      };

      config = {
        "enabled" = mkOverride 1002 null;
        "signers" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509Signers" = {

      options = {
        "accountID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "certificateAuthorityARN" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "certificateAuthorityID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "certificateAuthorityRef" = mkOption {
          description = "Reference field for CertificateAuthorityARN";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509SignersCertificateAuthorityRef"
            )
          );
        };
        "signingDelayInHours" = mkOption {
          description = "Hours before this CA starts signing. Sent only when the controller\ncreates or rotates to this CA, so changing it later has no effect.\nEnable uses one delay for all slots: the largest set in the spec.\nIAM does not return this value.";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "accountID" = mkOverride 1002 null;
        "certificateAuthorityARN" = mkOverride 1002 null;
        "certificateAuthorityID" = mkOverride 1002 null;
        "certificateAuthorityRef" = mkOverride 1002 null;
        "signingDelayInHours" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509SignersCertificateAuthorityRef" =
      {

        options = {
          "from" = mkOption {
            description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
            type = (
              types.nullOr (
                submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509SignersCertificateAuthorityRefFrom"
              )
            );
          };
        };

        config = {
          "from" = mkOverride 1002 null;
        };

      };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecOutboundSignerConfigX509SignersCertificateAuthorityRefFrom" =
      {

        options = {
          "name" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
          "namespace" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
        };

        config = {
          "name" = mkOverride 1002 null;
          "namespace" = mkOverride 1002 null;
        };

      };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderSpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusAckResourceMetadata"
            )
          );
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusConditions")
            )
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format, when the provider was created.";
          type = (types.nullOr types.str);
        };
        "outboundSigners" = mkOption {
          description = "The provider's outbound signing material. On a create this carries the JWT\nsigners only, one for each supported signing algorithm, plus the publishing\nendpoints. The X509 list is empty, because you attach a certificate authority\nafter the provider exists. Present only when the provider holds signing material.";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSigners"
            )
          );
        };
        "providerID" = mkOption {
          description = "The unique identifier of the provider, which does not change for the life\nof the provider. IAM prefixes it with AWPA for an account-scoped provider\nand AWPO for an organization-scoped provider.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "outboundSigners" = mkOverride 1002 null;
        "providerID" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSigners" = {

      options = {
        "bundleEndpointURL" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "jwt" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersJwt"
              )
            )
          );
        };
        "oidcIssuerURI" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "x509" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersX509"
              )
            )
          );
        };
      };

      config = {
        "bundleEndpointURL" = mkOverride 1002 null;
        "jwt" = mkOverride 1002 null;
        "oidcIssuerURI" = mkOverride 1002 null;
        "x509" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersJwt" = {

      options = {
        "configuration" = mkOption {
          description = "Contains the configuration of an IAM-managed JWT signing key.";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersJwtConfiguration"
            )
          );
        };
        "signingAlgorithm" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "startSigningTime" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "configuration" = mkOverride 1002 null;
        "signingAlgorithm" = mkOverride 1002 null;
        "startSigningTime" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersJwtConfiguration" = {

      options = {
        "keyAlgorithm" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "keyAlgorithm" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersX509" = {

      options = {
        "configuration" = mkOption {
          description = "Contains an Amazon Web Services Private CA certificate authority, identified\nby its ID and its owning account.";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersX509Configuration"
            )
          );
        };
        "discoveryExpirationTime" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "endSigningTime" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "startSigningTime" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "configuration" = mkOverride 1002 null;
        "discoveryExpirationTime" = mkOverride 1002 null;
        "endSigningTime" = mkOverride 1002 null;
        "startSigningTime" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProviderStatusOutboundSignersX509Configuration" = {

      options = {
        "accountID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "certificateAuthorityID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "accountID" = mkOverride 1002 null;
        "certificateAuthorityID" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplate" = {

      options = {
        "apiVersion" = mkOption {
          description = "APIVersion defines the versioned schema of this representation of an object.\nServers should convert recognized schemas to the latest internal value, and\nmay reject unrecognized values.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "Kind is a string value representing the REST resource this object represents.\nServers may infer this from the endpoint the client submits requests to.\nCannot be updated.\nIn CamelCase.\nMore info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds";
          type = (types.nullOr types.str);
        };
        "metadata" = mkOption {
          description = "Standard object's metadata. More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#metadata";
          type = (types.nullOr (globalSubmoduleOf "io.k8s.apimachinery.pkg.apis.meta.v1.ObjectMeta"));
        };
        "spec" = mkOption {
          description = "WorkloadIdentityTemplateSpec defines the desired state of WorkloadIdentityTemplate.";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpec"));
        };
        "status" = mkOption {
          description = "WorkloadIdentityTemplateStatus defines the observed state of WorkloadIdentityTemplate";
          type = (types.nullOr (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "spec" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpec" = {

      options = {
        "attestationPolicy" = mkOption {
          description = "The attestation policy that decides which workloads can be attested through\nthe template. A policy supplied here is equivalent to one supplied later\nby PutWorkloadIdentityTemplateAttestationPolicy (https://docs.aws.amazon.com/IAM/latest/APIReference/API_PutWorkloadIdentityTemplateAttestationPolicy.html).\n\nForbidden in template definition mode, where the service renders the policy\nfrom the definition.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u00FF]+$`";
          type = (types.nullOr types.str);
        };
        "description" = mkOption {
          description = "A description of the template. If you omit it, the template carries no description\nand responses omit the Description element.\n\nForbidden in template definition mode.\n\nRegex Pattern: `^[\\u0009\\u000A\\u000D\\u0020-\\u007E\\u00A1-\\u00FF]*$`";
          type = (types.nullOr types.str);
        };
        "name" = mkOption {
          description = "The name of the template. It is the leaf of the template's own resource ARN\nand it does not appear in any rendered identifier.\n\nRequired in direct authoring mode, and forbidden in template definition mode.\n\nRegex Pattern: `^[A-Za-z0-9_-]+$`";
          type = (types.nullOr types.str);
        };
        "pathPattern" = mkOption {
          description = "The pattern that workload identifiers are rendered from. For the pattern\ngrammar, and for the checks the regular expression cannot express, see WorkloadIdentityTemplatePathPatternType\n(https://docs.aws.amazon.com/IAM/latest/APIReference/API_WorkloadIdentityTemplatePathPatternType.html).\n\nRequired in direct authoring mode, and forbidden in template definition mode,\nwhere the service renders it from the definition.\n\nRegex Pattern: `^(?=.*\\{)(?:\\{[A-Za-z0-9:/._-]+\\}|(?!\\.{1,2}(?:/|$))[A-Za-z0-9._-]+)(?:/(?:\\{[A-Za-z0-9:/._-]+\\}|(?!\\.{1,2}(?:/|$))[A-Za-z0-9._-]+))*$`";
          type = (types.nullOr types.str);
        };
        "pathPrefix" = mkOption {
          description = "The namespace between the provider's naming root and the rendered pattern.\nSegments only, with no leading slash, no trailing slash and no empty segment.\n\nForbidden in template definition mode.\n\nRegex Pattern: `^(?!\\.{1,2}(?:/|$))[A-Za-z0-9._-]+(?:/(?!\\.{1,2}(?:/|$))[A-Za-z0-9._-]+)*$`";
          type = (types.nullOr types.str);
        };
        "resourceScope" = mkOption {
          description = "The scope the template is created at. An ORGANIZATION-scoped template belongs\nto your organization. If you do not include this parameter, it defaults to\nACCOUNT.\n\nAn ORGANIZATION-scoped template must reference an organization-scoped provider.\nAn ACCOUNT-scoped template can reference an account-scoped provider in your\naccount or an organization-scoped provider in your organization.\n\nForbidden in template definition mode.";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "A list of tags that you want to attach to the new template. Each tag consists\nof a key name and an associated value. Tag keys are case sensitive, and two\ntag keys that differ only in case are rejected with InvalidInputException.\nFor more information about tagging, see Tagging IAM resources (https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags.html)\nin the IAM User Guide.\n\nTags is accepted in both modes. A template definition never carries tags\nof its own.\n\nIf any one of the tags is invalid or if you exceed the allowed maximum number\nof tags, then the entire request fails and the resource is not created.";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecTags")
            )
          );
        };
        "templateDefinition" = mkOption {
          description = "The service-owned definition to render the template from, carrying only the\nvalues that definition leaves open. For the values a definition leaves open\nand the name of each, see WorkloadIdentityTemplateDefinitionType (https://docs.aws.amazon.com/IAM/latest/APIReference/API_WorkloadIdentityTemplateDefinitionType.html).\n\nSupplying this parameter selects template definition mode. It is forbidden\nin direct authoring mode.";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecTemplateDefinition"
            )
          );
        };
        "workloadIdentityProviderARN" = mkOption {
          description = "The Amazon Resource Name (ARN) of the workload identity provider to create\nthe template under.\n\nRequired in direct authoring mode, and forbidden in template definition mode,\nwhere the service renders it from the definition.";
          type = (types.nullOr types.str);
        };
        "workloadIdentityProviderRef" = mkOption {
          description = "AWSResourceReferenceWrapper provides a wrapper around *AWSResourceReference\ntype to provide more user friendly syntax for references using 'from' field\nEx:\nAPIIDRef:\n\n\tfrom:\n\t  name: my-api";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecWorkloadIdentityProviderRef"
            )
          );
        };
      };

      config = {
        "attestationPolicy" = mkOverride 1002 null;
        "description" = mkOverride 1002 null;
        "name" = mkOverride 1002 null;
        "pathPattern" = mkOverride 1002 null;
        "pathPrefix" = mkOverride 1002 null;
        "resourceScope" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
        "templateDefinition" = mkOverride 1002 null;
        "workloadIdentityProviderARN" = mkOverride 1002 null;
        "workloadIdentityProviderRef" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecTags" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecTemplateDefinition" = {

      options = {
        "replacementValues" = mkOption {
          description = "Contains the values you supply to a service-owned template definition, keyed\nby the name the definition gives each one.\n\nKeys are plain strings with no declared constraints, and each value is a\nWorkloadIdentityReplacementValueEntry (https://docs.aws.amazon.com/IAM/latest/APIReference/API_WorkloadIdentityReplacementValueEntry.html)\nobject.";
          type = (types.nullOr (types.attrsOf types.attrs));
        };
        "templateDefinitionARN" = mkOption {
          description = "The Amazon Resource Name (ARN). ARNs are unique identifiers for Amazon Web\nServices resources.\n\nFor more information about ARNs, go to Amazon Resource Names (ARNs) (https://docs.aws.amazon.com/general/latest/gr/aws-arns-and-namespaces.html)\nin the Amazon Web Services General Reference.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "replacementValues" = mkOverride 1002 null;
        "templateDefinitionARN" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecWorkloadIdentityProviderRef" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecWorkloadIdentityProviderRefFrom"
            )
          );
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateSpecWorkloadIdentityProviderRefFrom" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "namespace" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (
            types.nullOr (
              submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateStatusAckResourceMetadata"
            )
          );
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateStatusConditions")
            )
          );
        };
        "createDate" = mkOption {
          description = "The date and time, in ISO 8601 date-time format, when the template was created.";
          type = (types.nullOr types.str);
        };
        "templateID" = mkOption {
          description = "The template's immutable identifier, which is distinct from its ARN. IAM\nprefixes it with AWTA for an account-scoped template and AWTO for an organization-scoped\ntemplate. A template that is deleted and recreated under the same name keeps\nthe ARN but gets a new identifier.\n\nRegex Pattern: `^[\\w]+$`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "createDate" = mkOverride 1002 null;
        "templateID" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateStatusAckResourceMetadata" = {

      options = {
        "arn" = mkOption {
          description = "ARN is the Amazon Resource Name for the resource. This is a\nglobally-unique identifier and is set only by the ACK service controller\nonce the controller has orchestrated the creation of the resource OR\nwhen it has verified that an \"adopted\" resource (a resource where the\nARN annotation was set by the Kubernetes user on the CR) exists and\nmatches the supplied CR's Spec field values.\nhttps://github.com/aws/aws-controllers-k8s/issues/270";
          type = (types.nullOr types.str);
        };
        "ownerAccountID" = mkOption {
          description = "OwnerAccountID is the AWS Account ID of the account that owns the\nbackend AWS service API resource.";
          type = types.str;
        };
        "partition" = mkOption {
          description = "Partition is the AWS partition in which the resource exists or will exist";
          type = (types.nullOr types.str);
        };
        "region" = mkOption {
          description = "Region is the AWS region in which the resource exists or will exist.";
          type = types.str;
        };
      };

      config = {
        "arn" = mkOverride 1002 null;
        "partition" = mkOverride 1002 null;
      };

    };
    "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplateStatusConditions" = {

      options = {
        "lastTransitionTime" = mkOption {
          description = "Last time the condition transitioned from one status to another.";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "A human readable message indicating details about the transition.";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "observedGeneration represents the .metadata.generation that the condition was set based upon.\nFor instance, if .metadata.generation is currently 12, but the .status.conditions[x].observedGeneration\nis 9, the condition is out of date with respect to the current state of the instance.";
          type = (types.nullOr types.int);
        };
        "reason" = mkOption {
          description = "The reason for the condition's last transition.";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "Status of the condition, one of True, False, Unknown.";
          type = types.str;
        };
        "type" = mkOption {
          description = "Type is the type of the Condition";
          type = types.str;
        };
      };

      config = {
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };

  };
in
{
  # all resource versions
  options = {
    resources = {
      "iam.services.k8s.aws"."v1alpha1"."Group" = mkOption {
        description = "Group is the Schema for the Groups API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.Group" "groups" "Group" "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."InstanceProfile" = mkOption {
        description = "InstanceProfile is the Schema for the InstanceProfiles API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.InstanceProfile" "instanceprofiles"
              "InstanceProfile"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."OpenIDConnectProvider" = mkOption {
        description = "OpenIDConnectProvider is the Schema for the OpenIDConnectProviders API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.OpenIDConnectProvider"
              "openidconnectproviders"
              "OpenIDConnectProvider"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."Policy" = mkOption {
        description = "Policy is the Schema for the Policies API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.Policy" "policies" "Policy"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."Role" = mkOption {
        description = "Role is the Schema for the Roles API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.Role" "roles" "Role" "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."ServiceLinkedRole" = mkOption {
        description = "ServiceLinkedRole is the Schema for the ServiceLinkedRoles API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.ServiceLinkedRole" "servicelinkedroles"
              "ServiceLinkedRole"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."User" = mkOption {
        description = "User is the Schema for the Users API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.User" "users" "User" "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."WorkloadIdentityProvider" = mkOption {
        description = "WorkloadIdentityProvider is the Schema for the WorkloadIdentityProviders API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProvider"
              "workloadidentityproviders"
              "WorkloadIdentityProvider"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iam.services.k8s.aws"."v1alpha1"."WorkloadIdentityTemplate" = mkOption {
        description = "WorkloadIdentityTemplate is the Schema for the WorkloadIdentityTemplates API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplate"
              "workloadidentitytemplates"
              "WorkloadIdentityTemplate"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };

    }
    // {
      "iamGroups" = mkOption {
        description = "Group is the Schema for the Groups API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.Group" "groups" "Group" "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamInstanceProfiles" = mkOption {
        description = "InstanceProfile is the Schema for the InstanceProfiles API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.InstanceProfile" "instanceprofiles"
              "InstanceProfile"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamOpenIDConnectProviders" = mkOption {
        description = "OpenIDConnectProvider is the Schema for the OpenIDConnectProviders API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.OpenIDConnectProvider"
              "openidconnectproviders"
              "OpenIDConnectProvider"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamPolicies" = mkOption {
        description = "Policy is the Schema for the Policies API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.Policy" "policies" "Policy"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamRoles" = mkOption {
        description = "Role is the Schema for the Roles API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.Role" "roles" "Role" "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamServiceLinkedRoles" = mkOption {
        description = "ServiceLinkedRole is the Schema for the ServiceLinkedRoles API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.ServiceLinkedRole" "servicelinkedroles"
              "ServiceLinkedRole"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamUsers" = mkOption {
        description = "User is the Schema for the Users API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.User" "users" "User" "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "workloadIdentityProviders" = mkOption {
        description = "WorkloadIdentityProvider is the Schema for the WorkloadIdentityProviders API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.WorkloadIdentityProvider"
              "workloadidentityproviders"
              "WorkloadIdentityProvider"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "workloadIdentityTemplates" = mkOption {
        description = "WorkloadIdentityTemplate is the Schema for the WorkloadIdentityTemplates API";
        type = (
          types.attrsOf (
            submoduleForDefinition "iam.services.k8s.aws.v1alpha1.WorkloadIdentityTemplate"
              "workloadidentitytemplates"
              "WorkloadIdentityTemplate"
              "iam.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };

    };
  };

  config = {
    # expose resource definitions
    inherit definitions;

    # register resource types
    types = [
      {
        name = "groups";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "Group";
        attrName = "iamGroups";
      }
      {
        name = "instanceprofiles";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "InstanceProfile";
        attrName = "iamInstanceProfiles";
      }
      {
        name = "openidconnectproviders";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "OpenIDConnectProvider";
        attrName = "iamOpenIDConnectProviders";
      }
      {
        name = "policies";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "Policy";
        attrName = "iamPolicies";
      }
      {
        name = "roles";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "Role";
        attrName = "iamRoles";
      }
      {
        name = "servicelinkedroles";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "ServiceLinkedRole";
        attrName = "iamServiceLinkedRoles";
      }
      {
        name = "users";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "User";
        attrName = "iamUsers";
      }
      {
        name = "workloadidentityproviders";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "WorkloadIdentityProvider";
        attrName = "workloadIdentityProviders";
      }
      {
        name = "workloadidentitytemplates";
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "WorkloadIdentityTemplate";
        attrName = "workloadIdentityTemplates";
      }
    ];

    resources = {
      "iam.services.k8s.aws"."v1alpha1"."Group" = mkAliasDefinitions options.resources."iamGroups";
      "iam.services.k8s.aws"."v1alpha1"."InstanceProfile" =
        mkAliasDefinitions
          options.resources."iamInstanceProfiles";
      "iam.services.k8s.aws"."v1alpha1"."OpenIDConnectProvider" =
        mkAliasDefinitions
          options.resources."iamOpenIDConnectProviders";
      "iam.services.k8s.aws"."v1alpha1"."Policy" = mkAliasDefinitions options.resources."iamPolicies";
      "iam.services.k8s.aws"."v1alpha1"."Role" = mkAliasDefinitions options.resources."iamRoles";
      "iam.services.k8s.aws"."v1alpha1"."ServiceLinkedRole" =
        mkAliasDefinitions
          options.resources."iamServiceLinkedRoles";
      "iam.services.k8s.aws"."v1alpha1"."User" = mkAliasDefinitions options.resources."iamUsers";
      "iam.services.k8s.aws"."v1alpha1"."WorkloadIdentityProvider" =
        mkAliasDefinitions
          options.resources."workloadIdentityProviders";
      "iam.services.k8s.aws"."v1alpha1"."WorkloadIdentityTemplate" =
        mkAliasDefinitions
          options.resources."workloadIdentityTemplates";

    };

    # make all namespaced resources default to the
    # application's namespace
    defaults = [
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "Group";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "InstanceProfile";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "OpenIDConnectProvider";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "Policy";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "Role";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "ServiceLinkedRole";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "User";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "WorkloadIdentityProvider";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "iam.services.k8s.aws";
        version = "v1alpha1";
        kind = "WorkloadIdentityTemplate";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
    ];
  };
}
