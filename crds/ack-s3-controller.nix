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
    "s3.services.k8s.aws.v1alpha1.Bucket" = {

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
          description = "BucketSpec defines the desired state of Bucket.\n\nIn terms of implementation, a Bucket is a resource.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpec"));
        };
        "status" = mkOption {
          description = "BucketStatus defines the observed state of Bucket";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketStatus"));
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
    "s3.services.k8s.aws.v1alpha1.BucketSpec" = {

      options = {
        "abac" = mkOption {
          description = "The ABAC status of the general purpose bucket. When ABAC is enabled for the\ngeneral purpose bucket, you can use tags to manage access to the general\npurpose buckets as well as for cost tracking purposes. When ABAC is disabled\nfor the general purpose buckets, you can only use tags for cost tracking\npurposes. For more information, see Using tags with S3 general purpose buckets\n(https://docs.aws.amazon.com/AmazonS3/latest/userguide/buckets-tagging.html).";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAbac"));
        };
        "accelerate" = mkOption {
          description = "Container for setting the transfer acceleration state.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAccelerate"));
        };
        "acl" = mkOption {
          description = "The canned ACL to apply to the bucket.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "analytics" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalytics"))
          );
        };
        "cors" = mkOption {
          description = "Describes the cross-origin access configuration for objects in an Amazon\nS3 bucket. For more information, see Enabling Cross-Origin Resource Sharing\n(https://docs.aws.amazon.com/AmazonS3/latest/dev/cors.html) in the Amazon\nS3 User Guide.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecCors"));
        };
        "createBucketConfiguration" = mkOption {
          description = "The configuration information for the bucket.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecCreateBucketConfiguration")
          );
        };
        "encryption" = mkOption {
          description = "Specifies the default server-side-encryption configuration.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecEncryption"));
        };
        "grantFullControl" = mkOption {
          description = "Allows grantee the read, write, read ACP, and write ACP permissions on the\nbucket.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "grantRead" = mkOption {
          description = "Allows grantee to list the objects in the bucket.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "grantReadACP" = mkOption {
          description = "Allows grantee to read the bucket ACL.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "grantWrite" = mkOption {
          description = "Allows grantee to create new objects in the bucket.\n\nFor the bucket and object owners of existing objects, also allows deletions\nand overwrites of those objects.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "grantWriteACP" = mkOption {
          description = "Allows grantee to write the ACL for the applicable bucket.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "intelligentTiering" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTiering")
            )
          );
        };
        "inventory" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventory"))
          );
        };
        "lifecycle" = mkOption {
          description = "Container for lifecycle rules. You can add as many as 1,000 rules.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycle"));
        };
        "logging" = mkOption {
          description = "Container for logging status information.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLogging"));
        };
        "metrics" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecMetrics")));
        };
        "name" = mkOption {
          description = "The name of the bucket to create.\n\nGeneral purpose buckets - For information about bucket naming restrictions,\nsee Bucket naming rules (https://docs.aws.amazon.com/AmazonS3/latest/userguide/bucketnamingrules.html)\nin the Amazon S3 User Guide.\n\nDirectory buckets - When you use this operation with a directory bucket,\nyou must use path-style requests in the format https://s3express-control.region-code.amazonaws.com/bucket-name\n. Virtual-hosted-style requests aren't supported. Directory bucket names\nmust be unique in the chosen Zone (Availability Zone or Local Zone). Bucket\nnames must also follow the format bucket-base-name--zone-id--x-s3 (for example,\nDOC-EXAMPLE-BUCKET--usw2-az1--x-s3). For information about bucket naming\nrestrictions, see Directory bucket naming rules (https://docs.aws.amazon.com/AmazonS3/latest/userguide/directory-bucket-naming-rules.html)\nin the Amazon S3 User Guide";
          type = types.str;
        };
        "namespace" = mkOption {
          description = "Specifies the namespace where you want to create your general purpose bucket.\nWhen you create a general purpose bucket, you can choose to create a bucket\nin the shared global namespace or you can choose to create a bucket in your\naccount regional namespace. Your account regional namespace is a subdivision\nof the global namespace that only your account can create buckets in. For\nmore information on bucket namespaces, see Namespaces for general purpose\nbuckets (https://docs.aws.amazon.com/AmazonS3/latest/userguide/gpbucketnamespaces.html).\n\nGeneral purpose buckets in your account regional namespace must follow a\nspecific naming convention. These buckets consist of a bucket name prefix\nthat you create, and a suffix that contains your 12-digit Amazon Web Services\nAccount ID, the Amazon Web Services Region code, and ends with -an. Bucket\nnames must follow the format bucket-name-prefix-accountId-region-an (for\nexample, amzn-s3-demo-bucket-111122223333-us-west-2-an). For information\nabout bucket naming restrictions, see Account regional namespace naming rules\n(https://docs.aws.amazon.com/AmazonS3/latest/userguide/bucketnamingrules.html#account-regional-naming-rules)\nin the Amazon S3 User Guide.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.str);
        };
        "notification" = mkOption {
          description = "A container for specifying the notification configuration of the bucket.\nIf this element is empty, notifications are turned off for the bucket.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotification"));
        };
        "objectLockConfiguration" = mkOption {
          description = "The Object Lock configuration that you want to apply to the specified bucket.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecObjectLockConfiguration")
          );
        };
        "objectLockEnabledForBucket" = mkOption {
          description = "Specifies whether you want S3 Object Lock to be enabled for the new bucket.\n\nThis functionality is not supported for directory buckets.";
          type = (types.nullOr types.bool);
        };
        "objectOwnership" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "ownershipControls" = mkOption {
          description = "The OwnershipControls (BucketOwnerEnforced, BucketOwnerPreferred, or ObjectWriter)\nthat you want to apply to this Amazon S3 bucket.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecOwnershipControls"));
        };
        "policy" = mkOption {
          description = "The bucket policy as a JSON document.\n\nFor directory buckets, the only IAM action supported in the bucket policy\nis s3express:CreateSession.";
          type = (types.nullOr types.str);
        };
        "publicAccessBlock" = mkOption {
          description = "The PublicAccessBlock configuration that you want to apply to this Amazon\nS3 bucket. You can enable the configuration options in any combination. For\nmore information about when Amazon S3 considers a bucket or object public,\nsee The Meaning of \"Public\" (https://docs.aws.amazon.com/AmazonS3/latest/dev/access-control-block-public-access.html#access-control-block-public-access-policy-status)\nin the Amazon S3 User Guide.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecPublicAccessBlock"));
        };
        "replication" = mkOption {
          description = "A container for replication rules. You can add up to 1,000 rules. The maximum\nsize of a replication configuration is 2 MB.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplication"));
        };
        "requestPayment" = mkOption {
          description = "Container for Payer.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecRequestPayment"));
        };
        "tagging" = mkOption {
          description = "Container for the TagSet and Tag elements.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecTagging"));
        };
        "versioning" = mkOption {
          description = "Container for setting the versioning state.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecVersioning"));
        };
        "website" = mkOption {
          description = "Container for the request.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsite"));
        };
      };

      config = {
        "abac" = mkOverride 1002 null;
        "accelerate" = mkOverride 1002 null;
        "acl" = mkOverride 1002 null;
        "analytics" = mkOverride 1002 null;
        "cors" = mkOverride 1002 null;
        "createBucketConfiguration" = mkOverride 1002 null;
        "encryption" = mkOverride 1002 null;
        "grantFullControl" = mkOverride 1002 null;
        "grantRead" = mkOverride 1002 null;
        "grantReadACP" = mkOverride 1002 null;
        "grantWrite" = mkOverride 1002 null;
        "grantWriteACP" = mkOverride 1002 null;
        "intelligentTiering" = mkOverride 1002 null;
        "inventory" = mkOverride 1002 null;
        "lifecycle" = mkOverride 1002 null;
        "logging" = mkOverride 1002 null;
        "metrics" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
        "notification" = mkOverride 1002 null;
        "objectLockConfiguration" = mkOverride 1002 null;
        "objectLockEnabledForBucket" = mkOverride 1002 null;
        "objectOwnership" = mkOverride 1002 null;
        "ownershipControls" = mkOverride 1002 null;
        "policy" = mkOverride 1002 null;
        "publicAccessBlock" = mkOverride 1002 null;
        "replication" = mkOverride 1002 null;
        "requestPayment" = mkOverride 1002 null;
        "tagging" = mkOverride 1002 null;
        "versioning" = mkOverride 1002 null;
        "website" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAbac" = {

      options = {
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAccelerate" = {

      options = {
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalytics" = {

      options = {
        "filter" = mkOption {
          description = "The filter used to describe a set of objects for analyses. A filter must\nhave exactly one prefix, one tag, or one conjunction (AnalyticsAndOperator).\nIf no filter is provided, all objects will be considered in any analysis.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilter"));
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "storageClassAnalysis" = mkOption {
          description = "Specifies data related to access patterns to be collected and made available\nto analyze the tradeoffs between different storage classes for an Amazon\nS3 bucket.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysis")
          );
        };
      };

      config = {
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "storageClassAnalysis" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilter" = {

      options = {
        "and" = mkOption {
          description = "A conjunction (logical AND) of predicates, which is used in evaluating a\nmetrics filter. The operator must have at least two predicates in any combination,\nand an object must match all of the predicates for the filter to apply.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilterAnd"));
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tag" = mkOption {
          description = "A container of a key value name pair.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilterTag"));
        };
      };

      config = {
        "and" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tag" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilterAnd" = {

      options = {
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilterAndTags")
            )
          );
        };
      };

      config = {
        "prefix" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilterAndTags" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsFilterTag" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysis" = {

      options = {
        "dataExport" = mkOption {
          description = "Container for data related to the storage class analysis for an Amazon S3\nbucket for export.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysisDataExport"
            )
          );
        };
      };

      config = {
        "dataExport" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysisDataExport" = {

      options = {
        "destination" = mkOption {
          description = "Where to publish the analytics results.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysisDataExportDestination"
            )
          );
        };
        "outputSchemaVersion" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "destination" = mkOverride 1002 null;
        "outputSchemaVersion" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysisDataExportDestination" = {

      options = {
        "s3BucketDestination" = mkOption {
          description = "Contains information about where to publish the analytics results.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysisDataExportDestinationS3BucketDestination"
            )
          );
        };
      };

      config = {
        "s3BucketDestination" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecAnalyticsStorageClassAnalysisDataExportDestinationS3BucketDestination" =
      {

        options = {
          "bucket" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
          "bucketAccountID" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
          "format" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
          "prefix" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
        };

        config = {
          "bucket" = mkOverride 1002 null;
          "bucketAccountID" = mkOverride 1002 null;
          "format" = mkOverride 1002 null;
          "prefix" = mkOverride 1002 null;
        };

      };
    "s3.services.k8s.aws.v1alpha1.BucketSpecCors" = {

      options = {
        "corsRules" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecCorsCorsRules"))
          );
        };
      };

      config = {
        "corsRules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecCorsCorsRules" = {

      options = {
        "allowedHeaders" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "allowedMethods" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "allowedOrigins" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "exposeHeaders" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "maxAgeSeconds" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "allowedHeaders" = mkOverride 1002 null;
        "allowedMethods" = mkOverride 1002 null;
        "allowedOrigins" = mkOverride 1002 null;
        "exposeHeaders" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "maxAgeSeconds" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecCreateBucketConfiguration" = {

      options = {
        "bucket" = mkOption {
          description = "Specifies the information about the bucket that will be created. For more\ninformation about directory buckets, see Directory buckets (https://docs.aws.amazon.com/AmazonS3/latest/userguide/directory-buckets-overview.html)\nin the Amazon S3 User Guide.\n\nThis functionality is only supported by directory buckets.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecCreateBucketConfigurationBucket")
          );
        };
        "location" = mkOption {
          description = "Specifies the location where the bucket will be created.\n\nFor directory buckets, the location type is Availability Zone or Local Zone.\nFor more information about directory buckets, see Working with directory\nbuckets (https://docs.aws.amazon.com/AmazonS3/latest/userguide/directory-buckets-overview.html)\nin the Amazon S3 User Guide.\n\nThis functionality is only supported by directory buckets.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecCreateBucketConfigurationLocation"
            )
          );
        };
        "locationConstraint" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "bucket" = mkOverride 1002 null;
        "location" = mkOverride 1002 null;
        "locationConstraint" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecCreateBucketConfigurationBucket" = {

      options = {
        "dataRedundancy" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "type" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "dataRedundancy" = mkOverride 1002 null;
        "type" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecCreateBucketConfigurationLocation" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "type" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "type" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecEncryption" = {

      options = {
        "rules" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecEncryptionRules"))
          );
        };
      };

      config = {
        "rules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecEncryptionRules" = {

      options = {
        "applyServerSideEncryptionByDefault" = mkOption {
          description = "Describes the default server-side encryption to apply to new objects in the\nbucket. If a PUT Object request doesn't specify any server-side encryption,\nthis default encryption will be applied. For more information, see PutBucketEncryption\n(https://docs.aws.amazon.com/AmazonS3/latest/API/RESTBucketPUTencryption.html).\n\n   * General purpose buckets - If you don't specify a customer managed key\n   at configuration, Amazon S3 automatically creates an Amazon Web Services\n   KMS key (aws/s3) in your Amazon Web Services account the first time that\n   you add an object encrypted with SSE-KMS to a bucket. By default, Amazon\n   S3 uses this KMS key for SSE-KMS.\n\n   * Directory buckets - Your SSE-KMS configuration can only support 1 customer\n   managed key (https://docs.aws.amazon.com/kms/latest/developerguide/concepts.html#customer-cmk)\n   per directory bucket's lifetime. The Amazon Web Services managed key (https://docs.aws.amazon.com/kms/latest/developerguide/concepts.html#aws-managed-cmk)\n   (aws/s3) isn't supported.\n\n   * Directory buckets - For directory buckets, there are only two supported\n   options for server-side encryption: SSE-S3 and SSE-KMS.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecEncryptionRulesApplyServerSideEncryptionByDefault"
            )
          );
        };
        "bucketKeyEnabled" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "applyServerSideEncryptionByDefault" = mkOverride 1002 null;
        "bucketKeyEnabled" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecEncryptionRulesApplyServerSideEncryptionByDefault" = {

      options = {
        "kmsMasterKeyID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "sseAlgorithm" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "kmsMasterKeyID" = mkOverride 1002 null;
        "sseAlgorithm" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTiering" = {

      options = {
        "filter" = mkOption {
          description = "The Filter is used to identify objects that the S3 Intelligent-Tiering configuration\napplies to.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilter")
          );
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tierings" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringTierings")
            )
          );
        };
      };

      config = {
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
        "tierings" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilter" = {

      options = {
        "and" = mkOption {
          description = "A container for specifying S3 Intelligent-Tiering filters. The filters determine\nthe subset of objects to which the rule applies.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilterAnd")
          );
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tag" = mkOption {
          description = "A container of a key value name pair.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilterTag")
          );
        };
      };

      config = {
        "and" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tag" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilterAnd" = {

      options = {
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilterAndTags")
            )
          );
        };
      };

      config = {
        "prefix" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilterAndTags" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringFilterTag" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecIntelligentTieringTierings" = {

      options = {
        "accessTier" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "days" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "accessTier" = mkOverride 1002 null;
        "days" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventory" = {

      options = {
        "destination" = mkOption {
          description = "Specifies the S3 Inventory configuration for an Amazon S3 bucket.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestination"));
        };
        "filter" = mkOption {
          description = "Specifies an S3 Inventory filter. The inventory only includes objects that\nmeet the filter's criteria.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryFilter"));
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "includedObjectVersions" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "isEnabled" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
        "optionalFields" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "schedule" = mkOption {
          description = "Specifies the schedule for generating S3 Inventory results.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventorySchedule"));
        };
      };

      config = {
        "destination" = mkOverride 1002 null;
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "includedObjectVersions" = mkOverride 1002 null;
        "isEnabled" = mkOverride 1002 null;
        "optionalFields" = mkOverride 1002 null;
        "schedule" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestination" = {

      options = {
        "s3BucketDestination" = mkOption {
          description = "Contains the bucket name, file format, bucket owner (optional), and prefix\n(optional) where S3 Inventory results are published.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestinationS3BucketDestination"
            )
          );
        };
      };

      config = {
        "s3BucketDestination" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestinationS3BucketDestination" = {

      options = {
        "accountID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "bucket" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "encryption" = mkOption {
          description = "Contains the type of server-side encryption used to encrypt the S3 Inventory\nresults.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestinationS3BucketDestinationEncryption"
            )
          );
        };
        "format" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "accountID" = mkOverride 1002 null;
        "bucket" = mkOverride 1002 null;
        "encryption" = mkOverride 1002 null;
        "format" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestinationS3BucketDestinationEncryption" = {

      options = {
        "sseKMS" = mkOption {
          description = "Specifies the use of SSE-KMS to encrypt delivered inventory reports.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestinationS3BucketDestinationEncryptionSseKMS"
            )
          );
        };
      };

      config = {
        "sseKMS" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryDestinationS3BucketDestinationEncryptionSseKMS" = {

      options = {
        "keyID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "keyID" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventoryFilter" = {

      options = {
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "prefix" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecInventorySchedule" = {

      options = {
        "frequency" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "frequency" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycle" = {

      options = {
        "rules" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRules"))
          );
        };
      };

      config = {
        "rules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRules" = {

      options = {
        "abortIncompleteMultipartUpload" = mkOption {
          description = "Specifies the days since the initiation of an incomplete multipart upload\nthat Amazon S3 will wait before permanently removing all parts of the upload.\nFor more information, see Aborting Incomplete Multipart Uploads Using a Bucket\nLifecycle Configuration (https://docs.aws.amazon.com/AmazonS3/latest/dev/mpuoverview.html#mpu-abort-incomplete-mpu-lifecycle-config)\nin the Amazon S3 User Guide.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesAbortIncompleteMultipartUpload"
            )
          );
        };
        "expiration" = mkOption {
          description = "Container for the expiration for the lifecycle of the object.\n\nFor more information see, Managing your storage lifecycle (https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lifecycle-mgmt.html)\nin the Amazon S3 User Guide.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesExpiration")
          );
        };
        "filter" = mkOption {
          description = "The Filter is used to identify objects that a Lifecycle Rule applies to.\nA Filter can have exactly one of Prefix, Tag, ObjectSizeGreaterThan, ObjectSizeLessThan,\nor And specified. If the Filter element is left empty, the Lifecycle Rule\napplies to all objects in the bucket.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilter"));
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "noncurrentVersionExpiration" = mkOption {
          description = "Specifies when noncurrent object versions expire. Upon expiration, Amazon\nS3 permanently deletes the noncurrent object versions. You set this lifecycle\nconfiguration action on a bucket that has versioning enabled (or suspended)\nto request that Amazon S3 delete noncurrent object versions at a specific\nperiod in the object's lifetime.\n\nThis parameter applies to general purpose buckets only. It is not supported\nfor directory bucket lifecycle configurations.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesNoncurrentVersionExpiration"
            )
          );
        };
        "noncurrentVersionTransitions" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesNoncurrentVersionTransitions"
              )
            )
          );
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "transitions" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesTransitions")
            )
          );
        };
      };

      config = {
        "abortIncompleteMultipartUpload" = mkOverride 1002 null;
        "expiration" = mkOverride 1002 null;
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "noncurrentVersionExpiration" = mkOverride 1002 null;
        "noncurrentVersionTransitions" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
        "transitions" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesAbortIncompleteMultipartUpload" = {

      options = {
        "daysAfterInitiation" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "daysAfterInitiation" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesExpiration" = {

      options = {
        "date" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "days" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "expiredObjectDeleteMarker" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "date" = mkOverride 1002 null;
        "days" = mkOverride 1002 null;
        "expiredObjectDeleteMarker" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilter" = {

      options = {
        "and" = mkOption {
          description = "This is used in a Lifecycle Rule Filter to apply a logical AND to two or\nmore predicates. The Lifecycle Rule will apply to any object matching all\nof the predicates configured inside the And operator.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilterAnd")
          );
        };
        "objectSizeGreaterThan" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "objectSizeLessThan" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tag" = mkOption {
          description = "A container of a key value name pair.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilterTag")
          );
        };
      };

      config = {
        "and" = mkOverride 1002 null;
        "objectSizeGreaterThan" = mkOverride 1002 null;
        "objectSizeLessThan" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tag" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilterAnd" = {

      options = {
        "objectSizeGreaterThan" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "objectSizeLessThan" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilterAndTags")
            )
          );
        };
      };

      config = {
        "objectSizeGreaterThan" = mkOverride 1002 null;
        "objectSizeLessThan" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilterAndTags" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesFilterTag" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesNoncurrentVersionExpiration" = {

      options = {
        "newerNoncurrentVersions" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "noncurrentDays" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "newerNoncurrentVersions" = mkOverride 1002 null;
        "noncurrentDays" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesNoncurrentVersionTransitions" = {

      options = {
        "newerNoncurrentVersions" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "noncurrentDays" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "storageClass" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "newerNoncurrentVersions" = mkOverride 1002 null;
        "noncurrentDays" = mkOverride 1002 null;
        "storageClass" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLifecycleRulesTransitions" = {

      options = {
        "date" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "days" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "storageClass" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "date" = mkOverride 1002 null;
        "days" = mkOverride 1002 null;
        "storageClass" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLogging" = {

      options = {
        "loggingEnabled" = mkOption {
          description = "Describes where logs are stored and the prefix that Amazon S3 assigns to\nall log object keys for a bucket. For more information, see PUT Bucket logging\n(https://docs.aws.amazon.com/AmazonS3/latest/API/RESTBucketPUTlogging.html)\nin the Amazon S3 API Reference.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabled"));
        };
      };

      config = {
        "loggingEnabled" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabled" = {

      options = {
        "targetBucket" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "targetGrants" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetGrants"
              )
            )
          );
        };
        "targetObjectKeyFormat" = mkOption {
          description = "Amazon S3 key format for log objects. Only one format, PartitionedPrefix\nor SimplePrefix, is allowed.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetObjectKeyFormat"
            )
          );
        };
        "targetPrefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "targetBucket" = mkOverride 1002 null;
        "targetGrants" = mkOverride 1002 null;
        "targetObjectKeyFormat" = mkOverride 1002 null;
        "targetPrefix" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetGrants" = {

      options = {
        "grantee" = mkOption {
          description = "Container for the person being granted permissions.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetGrantsGrantee"
            )
          );
        };
        "permission" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "grantee" = mkOverride 1002 null;
        "permission" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetGrantsGrantee" = {

      options = {
        "displayName" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "emailAddress" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "type_" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "uRI" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "displayName" = mkOverride 1002 null;
        "emailAddress" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "type_" = mkOverride 1002 null;
        "uRI" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetObjectKeyFormat" = {

      options = {
        "partitionedPrefix" = mkOption {
          description = "Amazon S3 keys for log objects are partitioned in the following format:\n\n[DestinationPrefix][SourceAccountId]/[SourceRegion]/[SourceBucket]/[YYYY]/[MM]/[DD]/[YYYY]-[MM]-[DD]-[hh]-[mm]-[ss]-[UniqueString]\n\nPartitionedPrefix defaults to EventTime delivery when server access logs\nare delivered.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetObjectKeyFormatPartitionedPrefix"
            )
          );
        };
      };

      config = {
        "partitionedPrefix" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecLoggingLoggingEnabledTargetObjectKeyFormatPartitionedPrefix" =
      {

        options = {
          "partitionDateSource" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
        };

        config = {
          "partitionDateSource" = mkOverride 1002 null;
        };

      };
    "s3.services.k8s.aws.v1alpha1.BucketSpecMetrics" = {

      options = {
        "filter" = mkOption {
          description = "Specifies a metrics configuration filter. The metrics configuration only\nincludes objects that meet the filter's criteria. A filter must be a prefix,\nan object tag, an access point ARN, or a conjunction (MetricsAndOperator).\nFor more information, see PutBucketMetricsConfiguration (https://docs.aws.amazon.com/AmazonS3/latest/API/API_PutBucketMetricsConfiguration.html).";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilter"));
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilter" = {

      options = {
        "accessPointARN" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "and" = mkOption {
          description = "A conjunction (logical AND) of predicates, which is used in evaluating a\nmetrics filter. The operator must have at least two predicates, and an object\nmust match all of the predicates in order for the filter to apply.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilterAnd"));
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tag" = mkOption {
          description = "A container of a key value name pair.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilterTag"));
        };
      };

      config = {
        "accessPointARN" = mkOverride 1002 null;
        "and" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tag" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilterAnd" = {

      options = {
        "accessPointARN" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilterAndTags")
            )
          );
        };
      };

      config = {
        "accessPointARN" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilterAndTags" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecMetricsFilterTag" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotification" = {

      options = {
        "eventBridgeConfiguration" = mkOption {
          description = "A container for specifying the configuration for Amazon EventBridge.";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "lambdaFunctionConfigurations" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurations"
              )
            )
          );
        };
        "queueConfigurations" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurations")
            )
          );
        };
        "topicConfigurations" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurations")
            )
          );
        };
      };

      config = {
        "eventBridgeConfiguration" = mkOverride 1002 null;
        "lambdaFunctionConfigurations" = mkOverride 1002 null;
        "queueConfigurations" = mkOverride 1002 null;
        "topicConfigurations" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurations" = {

      options = {
        "events" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "filter" = mkOption {
          description = "Specifies object key name filtering rules. For information about key name\nfiltering, see Configuring event notifications using object key name filtering\n(https://docs.aws.amazon.com/AmazonS3/latest/userguide/notification-how-to-filtering.html)\nin the Amazon S3 User Guide.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurationsFilter"
            )
          );
        };
        "id" = mkOption {
          description = "An optional unique identifier for configurations in a notification configuration.\nIf you don't provide one, Amazon S3 will assign an ID.";
          type = (types.nullOr types.str);
        };
        "lambdaFunctionARN" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "events" = mkOverride 1002 null;
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "lambdaFunctionARN" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurationsFilter" = {

      options = {
        "key" = mkOption {
          description = "A container for object key name prefix and suffix filtering rules.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurationsFilterKey"
            )
          );
        };
      };

      config = {
        "key" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurationsFilterKey" = {

      options = {
        "filterRules" = mkOption {
          description = "A list of containers for the key-value pair that defines the criteria for\nthe filter rule.";
          type = (
            types.nullOr (
              coerceAttrsOfSubmodulesToListByKey
                "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurationsFilterKeyFilterRules"
                "name"
                [ ]
            )
          );
          apply = attrsToList;
        };
      };

      config = {
        "filterRules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationLambdaFunctionConfigurationsFilterKeyFilterRules" =
      {

        options = {
          "name" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
          "value" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
        };

        config = {
          "name" = mkOverride 1002 null;
          "value" = mkOverride 1002 null;
        };

      };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurations" = {

      options = {
        "events" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "filter" = mkOption {
          description = "Specifies object key name filtering rules. For information about key name\nfiltering, see Configuring event notifications using object key name filtering\n(https://docs.aws.amazon.com/AmazonS3/latest/userguide/notification-how-to-filtering.html)\nin the Amazon S3 User Guide.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurationsFilter"
            )
          );
        };
        "id" = mkOption {
          description = "An optional unique identifier for configurations in a notification configuration.\nIf you don't provide one, Amazon S3 will assign an ID.";
          type = (types.nullOr types.str);
        };
        "queueARN" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "events" = mkOverride 1002 null;
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "queueARN" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurationsFilter" = {

      options = {
        "key" = mkOption {
          description = "A container for object key name prefix and suffix filtering rules.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurationsFilterKey"
            )
          );
        };
      };

      config = {
        "key" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurationsFilterKey" = {

      options = {
        "filterRules" = mkOption {
          description = "A list of containers for the key-value pair that defines the criteria for\nthe filter rule.";
          type = (
            types.nullOr (
              coerceAttrsOfSubmodulesToListByKey
                "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurationsFilterKeyFilterRules"
                "name"
                [ ]
            )
          );
          apply = attrsToList;
        };
      };

      config = {
        "filterRules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationQueueConfigurationsFilterKeyFilterRules" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurations" = {

      options = {
        "events" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "filter" = mkOption {
          description = "Specifies object key name filtering rules. For information about key name\nfiltering, see Configuring event notifications using object key name filtering\n(https://docs.aws.amazon.com/AmazonS3/latest/userguide/notification-how-to-filtering.html)\nin the Amazon S3 User Guide.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurationsFilter"
            )
          );
        };
        "id" = mkOption {
          description = "An optional unique identifier for configurations in a notification configuration.\nIf you don't provide one, Amazon S3 will assign an ID.";
          type = (types.nullOr types.str);
        };
        "topicARN" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "events" = mkOverride 1002 null;
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "topicARN" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurationsFilter" = {

      options = {
        "key" = mkOption {
          description = "A container for object key name prefix and suffix filtering rules.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurationsFilterKey"
            )
          );
        };
      };

      config = {
        "key" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurationsFilterKey" = {

      options = {
        "filterRules" = mkOption {
          description = "A list of containers for the key-value pair that defines the criteria for\nthe filter rule.";
          type = (
            types.nullOr (
              coerceAttrsOfSubmodulesToListByKey
                "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurationsFilterKeyFilterRules"
                "name"
                [ ]
            )
          );
          apply = attrsToList;
        };
      };

      config = {
        "filterRules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecNotificationTopicConfigurationsFilterKeyFilterRules" = {

      options = {
        "name" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "value" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecObjectLockConfiguration" = {

      options = {
        "rule" = mkOption {
          description = "The container element for an Object Lock rule.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecObjectLockConfigurationRule")
          );
        };
      };

      config = {
        "rule" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecObjectLockConfigurationRule" = {

      options = {
        "defaultRetention" = mkOption {
          description = "The container element for optionally specifying the default Object Lock retention\nsettings for new objects placed in the specified bucket.\n\n   * The DefaultRetention settings require both a mode and a period.\n\n   * The DefaultRetention period can be either Days or Years but you must\n   select one. You cannot specify Days and Years at the same time.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecObjectLockConfigurationRuleDefaultRetention"
            )
          );
        };
      };

      config = {
        "defaultRetention" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecObjectLockConfigurationRuleDefaultRetention" = {

      options = {
        "days" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "mode" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "years" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "days" = mkOverride 1002 null;
        "mode" = mkOverride 1002 null;
        "years" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecOwnershipControls" = {

      options = {
        "rules" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecOwnershipControlsRules")
            )
          );
        };
      };

      config = {
        "rules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecOwnershipControlsRules" = {

      options = {
        "objectOwnership" = mkOption {
          description = "The container element for object ownership for a bucket's ownership controls.\n\nBucketOwnerPreferred - Objects uploaded to the bucket change ownership to\nthe bucket owner if the objects are uploaded with the bucket-owner-full-control\ncanned ACL.\n\nObjectWriter - The uploading account will own the object if the object is\nuploaded with the bucket-owner-full-control canned ACL.\n\nBucketOwnerEnforced - Access control lists (ACLs) are disabled and no longer\naffect permissions. The bucket owner automatically owns and has full control\nover every object in the bucket. The bucket only accepts PUT requests that\ndon't specify an ACL or specify bucket owner full control ACLs (such as the\npredefined bucket-owner-full-control canned ACL or a custom ACL in XML format\nthat grants the same permissions).\n\nBy default, ObjectOwnership is set to BucketOwnerEnforced and ACLs are disabled.\nWe recommend keeping ACLs disabled, except in uncommon use cases where you\nmust control access for each object individually. For more information about\nS3 Object Ownership, see Controlling ownership of objects and disabling ACLs\nfor your bucket (https://docs.aws.amazon.com/AmazonS3/latest/userguide/about-object-ownership.html)\nin the Amazon S3 User Guide.\n\nThis functionality is not supported for directory buckets. Directory buckets\nuse the bucket owner enforced setting for S3 Object Ownership.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "objectOwnership" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecPublicAccessBlock" = {

      options = {
        "blockPublicACLs" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
        "blockPublicPolicy" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
        "ignorePublicACLs" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
        "restrictPublicBuckets" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "blockPublicACLs" = mkOverride 1002 null;
        "blockPublicPolicy" = mkOverride 1002 null;
        "ignorePublicACLs" = mkOverride 1002 null;
        "restrictPublicBuckets" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplication" = {

      options = {
        "role" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "roleRef" = mkOption {
          description = "Reference field for Role";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRoleRef"));
        };
        "rules" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRules"))
          );
        };
      };

      config = {
        "role" = mkOverride 1002 null;
        "roleRef" = mkOverride 1002 null;
        "rules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRoleRef" = {

      options = {
        "from" = mkOption {
          description = "AWSResourceReference provides all the values necessary to reference another\nk8s resource for finding the identifier(Id/ARN/Name)";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRoleRefFrom"));
        };
      };

      config = {
        "from" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRoleRefFrom" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRules" = {

      options = {
        "deleteMarkerReplication" = mkOption {
          description = "Specifies whether Amazon S3 replicates delete markers. If you specify a Filter\nin your replication configuration, you must also include a DeleteMarkerReplication\nelement. If your Filter includes a Tag element, the DeleteMarkerReplication\nStatus must be set to Disabled, because Amazon S3 does not support replicating\ndelete markers for tag-based rules. For an example configuration, see Basic\nRule Configuration (https://docs.aws.amazon.com/AmazonS3/latest/dev/replication-add-config.html#replication-config-min-rule-config).\n\nFor more information about delete marker replication, see Basic Rule Configuration\n(https://docs.aws.amazon.com/AmazonS3/latest/dev/delete-marker-replication.html).\n\nIf you are using an earlier version of the replication configuration, Amazon\nS3 handles replication of delete markers differently. For more information,\nsee Backward Compatibility (https://docs.aws.amazon.com/AmazonS3/latest/dev/replication-add-config.html#replication-backward-compat-considerations).";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDeleteMarkerReplication"
            )
          );
        };
        "destination" = mkOption {
          description = "Specifies information about where to publish analysis or configuration results\nfor an Amazon S3 bucket and S3 Replication Time Control (S3 RTC).";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestination")
          );
        };
        "existingObjectReplication" = mkOption {
          description = "Optional configuration to replicate existing source bucket objects.\n\nThis parameter is no longer supported. To replicate existing objects, see\nReplicating existing objects with S3 Batch Replication (https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-batch-replication-batch.html)\nin the Amazon S3 User Guide.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesExistingObjectReplication"
            )
          );
        };
        "filter" = mkOption {
          description = "A filter that identifies the subset of objects to which the replication rule\napplies. A Filter must specify exactly one Prefix, Tag, or an And child element.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilter"));
        };
        "id" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "priority" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "sourceSelectionCriteria" = mkOption {
          description = "A container that describes additional filters for identifying the source\nobjects that you want to replicate. You can choose to enable or disable the\nreplication of these objects. Currently, Amazon S3 supports only the filter\nthat you can specify for objects created with server-side encryption using\na customer managed key stored in Amazon Web Services Key Management Service\n(SSE-KMS).";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesSourceSelectionCriteria"
            )
          );
        };
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "deleteMarkerReplication" = mkOverride 1002 null;
        "destination" = mkOverride 1002 null;
        "existingObjectReplication" = mkOverride 1002 null;
        "filter" = mkOverride 1002 null;
        "id" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "priority" = mkOverride 1002 null;
        "sourceSelectionCriteria" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDeleteMarkerReplication" = {

      options = {
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestination" = {

      options = {
        "accessControlTranslation" = mkOption {
          description = "A container for information about access control for replicas.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationAccessControlTranslation"
            )
          );
        };
        "account" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "bucket" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "encryptionConfiguration" = mkOption {
          description = "Specifies encryption-related information for an Amazon S3 bucket that is\na destination for replicated objects.\n\nIf you're specifying a customer managed KMS key, we recommend using a fully\nqualified KMS key ARN. If you use a KMS key alias instead, then KMS resolves\nthe key within the requester’s account. This behavior can result in data\nthat's encrypted with a KMS key that belongs to the requester, and not the\nbucket owner.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationEncryptionConfiguration"
            )
          );
        };
        "metrics" = mkOption {
          description = "A container specifying replication metrics-related settings enabling replication\nmetrics and events.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationMetrics"
            )
          );
        };
        "replicationTime" = mkOption {
          description = "A container specifying S3 Replication Time Control (S3 RTC) related information,\nincluding whether S3 RTC is enabled and the time when all objects and operations\non objects must be replicated. Must be specified together with a Metrics\nblock.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationReplicationTime"
            )
          );
        };
        "storageClass" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "accessControlTranslation" = mkOverride 1002 null;
        "account" = mkOverride 1002 null;
        "bucket" = mkOverride 1002 null;
        "encryptionConfiguration" = mkOverride 1002 null;
        "metrics" = mkOverride 1002 null;
        "replicationTime" = mkOverride 1002 null;
        "storageClass" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationAccessControlTranslation" = {

      options = {
        "owner" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "owner" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationEncryptionConfiguration" = {

      options = {
        "replicaKMSKeyID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "replicaKMSKeyID" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationMetrics" = {

      options = {
        "eventThreshold" = mkOption {
          description = "A container specifying the time value for S3 Replication Time Control (S3\nRTC) and replication metrics EventThreshold.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationMetricsEventThreshold"
            )
          );
        };
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "eventThreshold" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationMetricsEventThreshold" = {

      options = {
        "minutes" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "minutes" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationReplicationTime" = {

      options = {
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "time" = mkOption {
          description = "A container specifying the time value for S3 Replication Time Control (S3\nRTC) and replication metrics EventThreshold.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationReplicationTimeTime"
            )
          );
        };
      };

      config = {
        "status" = mkOverride 1002 null;
        "time" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesDestinationReplicationTimeTime" = {

      options = {
        "minutes" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "minutes" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesExistingObjectReplication" = {

      options = {
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilter" = {

      options = {
        "and" = mkOption {
          description = "A container for specifying rule filters. The filters determine the subset\nof objects to which the rule applies. This element is required only if you\nspecify more than one filter.\n\nFor example:\n\n   * If you specify both a Prefix and a Tag filter, wrap these filters in\n   an And tag.\n\n   * If you specify a filter based on multiple tags, wrap the Tag elements\n   in an And tag.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilterAnd")
          );
        };
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tag" = mkOption {
          description = "A container of a key value name pair.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilterTag")
          );
        };
      };

      config = {
        "and" = mkOverride 1002 null;
        "prefix" = mkOverride 1002 null;
        "tag" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilterAnd" = {

      options = {
        "prefix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "tags" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilterAndTags")
            )
          );
        };
      };

      config = {
        "prefix" = mkOverride 1002 null;
        "tags" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilterAndTags" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesFilterTag" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesSourceSelectionCriteria" = {

      options = {
        "replicaModifications" = mkOption {
          description = "A filter that you can specify for selection for modifications on replicas.\nAmazon S3 doesn't replicate replica modifications by default. In the latest\nversion of replication configuration (when Filter is specified), you can\nspecify this element and set the status to Enabled to replicate modifications\non replicas.\n\nIf you don't specify the Filter element, Amazon S3 assumes that the replication\nconfiguration is the earlier version, V1. In the earlier version, this element\nis not allowed.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesSourceSelectionCriteriaReplicaModifications"
            )
          );
        };
        "sseKMSEncryptedObjects" = mkOption {
          description = "A container for filter information for the selection of S3 objects encrypted\nwith Amazon Web Services KMS.";
          type = (
            types.nullOr (
              submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesSourceSelectionCriteriaSseKMSEncryptedObjects"
            )
          );
        };
      };

      config = {
        "replicaModifications" = mkOverride 1002 null;
        "sseKMSEncryptedObjects" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesSourceSelectionCriteriaReplicaModifications" =
      {

        options = {
          "status" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
        };

        config = {
          "status" = mkOverride 1002 null;
        };

      };
    "s3.services.k8s.aws.v1alpha1.BucketSpecReplicationRulesSourceSelectionCriteriaSseKMSEncryptedObjects" =
      {

        options = {
          "status" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
        };

        config = {
          "status" = mkOverride 1002 null;
        };

      };
    "s3.services.k8s.aws.v1alpha1.BucketSpecRequestPayment" = {

      options = {
        "payer" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "payer" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecTagging" = {

      options = {
        "tagSet" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecTaggingTagSet"))
          );
        };
      };

      config = {
        "tagSet" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecTaggingTagSet" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketSpecVersioning" = {

      options = {
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "status" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsite" = {

      options = {
        "errorDocument" = mkOption {
          description = "The error information.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteErrorDocument"));
        };
        "indexDocument" = mkOption {
          description = "Container for the Suffix element.";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteIndexDocument"));
        };
        "redirectAllRequestsTo" = mkOption {
          description = "Specifies the redirect behavior of all requests to a website endpoint of\nan Amazon S3 bucket.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRedirectAllRequestsTo")
          );
        };
        "routingRules" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRoutingRules")
            )
          );
        };
      };

      config = {
        "errorDocument" = mkOverride 1002 null;
        "indexDocument" = mkOverride 1002 null;
        "redirectAllRequestsTo" = mkOverride 1002 null;
        "routingRules" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteErrorDocument" = {

      options = {
        "key" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteIndexDocument" = {

      options = {
        "suffix" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "suffix" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRedirectAllRequestsTo" = {

      options = {
        "hostName" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "protocol" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "hostName" = mkOverride 1002 null;
        "protocol" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRoutingRules" = {

      options = {
        "condition" = mkOption {
          description = "A container for describing a condition that must be met for the specified\nredirect to apply. For example, 1. If request is for pages in the /docs folder,\nredirect to the /documents folder. 2. If request results in HTTP error 4xx,\nredirect request to another host where you might process the error.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRoutingRulesCondition")
          );
        };
        "redirect" = mkOption {
          description = "Specifies how requests are redirected. In the event of an error, you can\nspecify a different error code to return.";
          type = (
            types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRoutingRulesRedirect")
          );
        };
      };

      config = {
        "condition" = mkOverride 1002 null;
        "redirect" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRoutingRulesCondition" = {

      options = {
        "httpErrorCodeReturnedEquals" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "keyPrefixEquals" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "httpErrorCodeReturnedEquals" = mkOverride 1002 null;
        "keyPrefixEquals" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketSpecWebsiteRoutingRulesRedirect" = {

      options = {
        "hostName" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "httpRedirectCode" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "protocol" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "replaceKeyPrefixWith" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "replaceKeyWith" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "hostName" = mkOverride 1002 null;
        "httpRedirectCode" = mkOverride 1002 null;
        "protocol" = mkOverride 1002 null;
        "replaceKeyPrefixWith" = mkOverride 1002 null;
        "replaceKeyWith" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketStatus" = {

      options = {
        "ackResourceMetadata" = mkOption {
          description = "All CRs managed by ACK have a common `Status.ACKResourceMetadata` member\nthat is used to contain resource sync state, account ownership,\nconstructed ARN for the resource";
          type = (types.nullOr (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketStatusAckResourceMetadata"));
        };
        "conditions" = mkOption {
          description = "All CRs managed by ACK have a common `Status.Conditions` member that\ncontains a collection of `ackv1alpha1.Condition` objects that describe\nthe various terminal states of the CR and its backend AWS service API\nresource";
          type = (
            types.nullOr (types.listOf (submoduleOf "s3.services.k8s.aws.v1alpha1.BucketStatusConditions"))
          );
        };
        "location" = mkOption {
          description = "A forward slash followed by the name of the bucket.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "ackResourceMetadata" = mkOverride 1002 null;
        "conditions" = mkOverride 1002 null;
        "location" = mkOverride 1002 null;
      };

    };
    "s3.services.k8s.aws.v1alpha1.BucketStatusAckResourceMetadata" = {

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
    "s3.services.k8s.aws.v1alpha1.BucketStatusConditions" = {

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
    "services.k8s.aws.v1alpha1.FieldExport" = {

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
          description = "FieldExportSpec defines the desired state of the FieldExport.";
          type = (types.nullOr (submoduleOf "services.k8s.aws.v1alpha1.FieldExportSpec"));
        };
        "status" = mkOption {
          description = "FieldExportStatus defines the observed status of the FieldExport.";
          type = (types.nullOr (submoduleOf "services.k8s.aws.v1alpha1.FieldExportStatus"));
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
    "services.k8s.aws.v1alpha1.FieldExportSpec" = {

      options = {
        "from" = mkOption {
          description = "ResourceFieldSelector provides the values necessary to identify an individual\nfield on an individual K8s resource.";
          type = (submoduleOf "services.k8s.aws.v1alpha1.FieldExportSpecFrom");
        };
        "to" = mkOption {
          description = "FieldExportTarget provides the values necessary to identify the\noutput path for a field export.";
          type = (submoduleOf "services.k8s.aws.v1alpha1.FieldExportSpecTo");
        };
      };

      config = { };

    };
    "services.k8s.aws.v1alpha1.FieldExportSpecFrom" = {

      options = {
        "path" = mkOption {
          description = "";
          type = types.str;
        };
        "resource" = mkOption {
          description = "NamespacedResource provides all the values necessary to identify an ACK\nresource of a given type (within the same namespace as the custom resource\ncontaining this type).";
          type = (submoduleOf "services.k8s.aws.v1alpha1.FieldExportSpecFromResource");
        };
      };

      config = { };

    };
    "services.k8s.aws.v1alpha1.FieldExportSpecFromResource" = {

      options = {
        "group" = mkOption {
          description = "";
          type = types.str;
        };
        "kind" = mkOption {
          description = "";
          type = types.str;
        };
        "name" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = { };

    };
    "services.k8s.aws.v1alpha1.FieldExportSpecTo" = {

      options = {
        "key" = mkOption {
          description = "Key overrides the default value (`<namespace>.<FieldExport-resource-name>`) for the FieldExport target";
          type = (types.nullOr types.str);
        };
        "kind" = mkOption {
          description = "FieldExportOutputType represents all types that can be produced by a field\nexport operation";
          type = (
            types.enum [
              "configmap"
              "secret"
            ]
          );
        };
        "name" = mkOption {
          description = "";
          type = types.str;
        };
        "namespace" = mkOption {
          description = "Namespace is marked as optional, so we cannot compose `NamespacedName`";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "key" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };
    "services.k8s.aws.v1alpha1.FieldExportStatus" = {

      options = {
        "conditions" = mkOption {
          description = "A collection of `ackv1alpha1.Condition` objects that describe the various\nrecoverable states of the field CR";
          type = (types.listOf (submoduleOf "services.k8s.aws.v1alpha1.FieldExportStatusConditions"));
        };
      };

      config = { };

    };
    "services.k8s.aws.v1alpha1.FieldExportStatusConditions" = {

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
    "services.k8s.aws.v1alpha1.IAMRoleSelector" = {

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
          description = "";
          type = (types.nullOr (submoduleOf "services.k8s.aws.v1alpha1.IAMRoleSelectorSpec"));
        };
        "status" = mkOption {
          description = "";
          type = (types.nullOr types.attrs);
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
    "services.k8s.aws.v1alpha1.IAMRoleSelectorSpec" = {

      options = {
        "arn" = mkOption {
          description = "";
          type = types.str;
        };
        "namespaceSelector" = mkOption {
          description = "IAMRoleSelectorSpec defines the desired state of IAMRoleSelector";
          type = (
            types.nullOr (submoduleOf "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecNamespaceSelector")
          );
        };
        "resourceLabelSelector" = mkOption {
          description = "LabelSelector is a label query over a set of resources.";
          type = (
            types.nullOr (submoduleOf "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecResourceLabelSelector")
          );
        };
        "resourceTypeSelector" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecResourceTypeSelector")
            )
          );
        };
      };

      config = {
        "namespaceSelector" = mkOverride 1002 null;
        "resourceLabelSelector" = mkOverride 1002 null;
        "resourceTypeSelector" = mkOverride 1002 null;
      };

    };
    "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecNamespaceSelector" = {

      options = {
        "labelSelector" = mkOption {
          description = "LabelSelector is a label query over a set of resources.";
          type = (
            types.nullOr (
              submoduleOf "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecNamespaceSelectorLabelSelector"
            )
          );
        };
        "names" = mkOption {
          description = "";
          type = (types.listOf types.str);
        };
      };

      config = {
        "labelSelector" = mkOverride 1002 null;
      };

    };
    "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecNamespaceSelectorLabelSelector" = {

      options = {
        "matchLabels" = mkOption {
          description = "";
          type = (types.attrsOf types.str);
        };
      };

      config = { };

    };
    "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecResourceLabelSelector" = {

      options = {
        "matchLabels" = mkOption {
          description = "";
          type = (types.attrsOf types.str);
        };
      };

      config = { };

    };
    "services.k8s.aws.v1alpha1.IAMRoleSelectorSpecResourceTypeSelector" = {

      options = {
        "group" = mkOption {
          description = "";
          type = types.str;
        };
        "kind" = mkOption {
          description = "";
          type = types.str;
        };
        "version" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = { };

    };

  };
in
{
  # all resource versions
  options = {
    resources = {
      "s3.services.k8s.aws"."v1alpha1"."Bucket" = mkOption {
        description = "Bucket is the Schema for the Buckets API";
        type = (
          types.attrsOf (
            submoduleForDefinition "s3.services.k8s.aws.v1alpha1.Bucket" "buckets" "Bucket"
              "s3.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "services.k8s.aws"."v1alpha1"."FieldExport" = mkOption {
        description = "FieldExport is the schema for the FieldExport API.";
        type = (
          types.attrsOf (
            submoduleForDefinition "services.k8s.aws.v1alpha1.FieldExport" "fieldexports" "FieldExport"
              "services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "services.k8s.aws"."v1alpha1"."IAMRoleSelector" = mkOption {
        description = "IAMRoleSelector is the schema for the IAMRoleSelector API.";
        type = (
          types.attrsOf (
            submoduleForDefinition "services.k8s.aws.v1alpha1.IAMRoleSelector" "iamroleselectors"
              "IAMRoleSelector"
              "services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };

    }
    // {
      "s3Buckets" = mkOption {
        description = "Bucket is the Schema for the Buckets API";
        type = (
          types.attrsOf (
            submoduleForDefinition "s3.services.k8s.aws.v1alpha1.Bucket" "buckets" "Bucket"
              "s3.services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "fieldExports" = mkOption {
        description = "FieldExport is the schema for the FieldExport API.";
        type = (
          types.attrsOf (
            submoduleForDefinition "services.k8s.aws.v1alpha1.FieldExport" "fieldexports" "FieldExport"
              "services.k8s.aws"
              "v1alpha1"
          )
        );
        default = { };
      };
      "iamRoleSelectors" = mkOption {
        description = "IAMRoleSelector is the schema for the IAMRoleSelector API.";
        type = (
          types.attrsOf (
            submoduleForDefinition "services.k8s.aws.v1alpha1.IAMRoleSelector" "iamroleselectors"
              "IAMRoleSelector"
              "services.k8s.aws"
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
        name = "buckets";
        group = "s3.services.k8s.aws";
        version = "v1alpha1";
        kind = "Bucket";
        attrName = "s3Buckets";
      }
      {
        name = "fieldexports";
        group = "services.k8s.aws";
        version = "v1alpha1";
        kind = "FieldExport";
        attrName = "fieldExports";
      }
      {
        name = "iamroleselectors";
        group = "services.k8s.aws";
        version = "v1alpha1";
        kind = "IAMRoleSelector";
        attrName = "iamRoleSelectors";
      }
    ];

    resources = {
      "s3.services.k8s.aws"."v1alpha1"."Bucket" = mkAliasDefinitions options.resources."s3Buckets";
      "services.k8s.aws"."v1alpha1"."FieldExport" = mkAliasDefinitions options.resources."fieldExports";
      "services.k8s.aws"."v1alpha1"."IAMRoleSelector" =
        mkAliasDefinitions
          options.resources."iamRoleSelectors";

    };

    # make all namespaced resources default to the
    # application's namespace
    defaults = [
      {
        group = "s3.services.k8s.aws";
        version = "v1alpha1";
        kind = "Bucket";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
      {
        group = "services.k8s.aws";
        version = "v1alpha1";
        kind = "FieldExport";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
    ];
  };
}
