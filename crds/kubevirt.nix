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
    "kubevirt.io.v1.KubeVirt" = {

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
          type = (submoduleOf "kubevirt.io.v1.KubeVirtSpec");
        };
        "status" = mkOption {
          description = "KubeVirtStatus represents information pertaining to a KubeVirt deployment.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtStatus"));
        };
      };

      config = {
        "apiVersion" = mkOverride 1002 null;
        "kind" = mkOverride 1002 null;
        "metadata" = mkOverride 1002 null;
        "status" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpec" = {

      options = {
        "certificateRotateStrategy" = mkOption {
          description = "";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategy"));
        };
        "configuration" = mkOption {
          description = "holds kubevirt configurations.\nsame as the virt-configMap";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfiguration"));
        };
        "customizeComponents" = mkOption {
          description = "";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecCustomizeComponents"));
        };
        "imagePullPolicy" = mkOption {
          description = "The ImagePullPolicy to use for KubeVirt operator-managed infrastructure\nimages (virt-api, virt-controller, virt-handler, virt-exportproxy, etc.).\nFor pull policy of user workload pods, see\nspec.configuration.imagePullPolicy.";
          type = (types.nullOr types.str);
        };
        "imagePullSecrets" = mkOption {
          description = "The imagePullSecrets to pull the container images from\nDefaults to none";
          type = (
            types.nullOr (
              coerceAttrsOfSubmodulesToListByKey "kubevirt.io.v1.KubeVirtSpecImagePullSecrets" "name" [ ]
            )
          );
          apply = attrsToList;
        };
        "imageRegistry" = mkOption {
          description = "The image registry to pull the container images from\nDefaults to the same registry the operator's container image is pulled from.";
          type = (types.nullOr types.str);
        };
        "imageTag" = mkOption {
          description = "The image tag to use for the continer images installed.\nDefaults to the same tag as the operator's container image.";
          type = (types.nullOr types.str);
        };
        "infra" = mkOption {
          description = "selectors and tolerations that should apply to KubeVirt infrastructure components";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfra"));
        };
        "monitorAccount" = mkOption {
          description = "The name of the Prometheus service account that needs read-access to KubeVirt endpoints\nDefaults to prometheus-k8s";
          type = (types.nullOr types.str);
        };
        "monitorNamespace" = mkOption {
          description = "The namespace Prometheus is deployed in\nDefaults to openshift-monitor";
          type = (types.nullOr types.str);
        };
        "productComponent" = mkOption {
          description = "Designate the apps.kubevirt.io/component label for KubeVirt components.\nUseful if KubeVirt is included as part of a product.\nIf ProductComponent is not specified, the component label default value is kubevirt.";
          type = (types.nullOr types.str);
        };
        "productName" = mkOption {
          description = "Designate the apps.kubevirt.io/part-of label for KubeVirt components.\nUseful if KubeVirt is included as part of a product.\nIf ProductName is not specified, the part-of label will be omitted.";
          type = (types.nullOr types.str);
        };
        "productVersion" = mkOption {
          description = "Designate the apps.kubevirt.io/version label for KubeVirt components.\nUseful if KubeVirt is included as part of a product.\nIf ProductVersion is not specified, KubeVirt's version will be used.";
          type = (types.nullOr types.str);
        };
        "serviceMonitorNamespace" = mkOption {
          description = "The namespace the service monitor will be deployed\n When ServiceMonitorNamespace is set, then we'll install the service monitor object in that namespace\notherwise we will use the monitoring namespace.";
          type = (types.nullOr types.str);
        };
        "synchronizationPlacement" = mkOption {
          description = "SynchronizationPlacement allows customization of node placement for synchronization controllers.\nThis can be used to schedule sync controllers on specific nodes (e.g., nodes with access to\nthe cross-cluster migration network). By default, sync controllers use control-plane placement.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacement"));
        };
        "synchronizationPort" = mkOption {
          description = "Specify the port to listen on for VMI status synchronization traffic. Default is 9185";
          type = (types.nullOr types.str);
        };
        "uninstallStrategy" = mkOption {
          description = "Specifies if kubevirt can be deleted if workloads are still present.\nThis is mainly a precaution to avoid accidental data loss";
          type = (types.nullOr types.str);
        };
        "workloadUpdateStrategy" = mkOption {
          description = "WorkloadUpdateStrategy defines at the cluster level how to handle\nautomated workload updates";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadUpdateStrategy"));
        };
        "workloads" = mkOption {
          description = "selectors and tolerations that should apply to KubeVirt workloads";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloads"));
        };
      };

      config = {
        "certificateRotateStrategy" = mkOverride 1002 null;
        "configuration" = mkOverride 1002 null;
        "customizeComponents" = mkOverride 1002 null;
        "imagePullPolicy" = mkOverride 1002 null;
        "imagePullSecrets" = mkOverride 1002 null;
        "imageRegistry" = mkOverride 1002 null;
        "imageTag" = mkOverride 1002 null;
        "infra" = mkOverride 1002 null;
        "monitorAccount" = mkOverride 1002 null;
        "monitorNamespace" = mkOverride 1002 null;
        "productComponent" = mkOverride 1002 null;
        "productName" = mkOverride 1002 null;
        "productVersion" = mkOverride 1002 null;
        "serviceMonitorNamespace" = mkOverride 1002 null;
        "synchronizationPlacement" = mkOverride 1002 null;
        "synchronizationPort" = mkOverride 1002 null;
        "uninstallStrategy" = mkOverride 1002 null;
        "workloadUpdateStrategy" = mkOverride 1002 null;
        "workloads" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategy" = {

      options = {
        "selfSigned" = mkOption {
          description = "";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategySelfSigned")
          );
        };
      };

      config = {
        "selfSigned" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategySelfSigned" = {

      options = {
        "ca" = mkOption {
          description = "CA configuration\nCA certs are kept in the CA bundle as long as they are valid";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategySelfSignedCa")
          );
        };
        "caOverlapInterval" = mkOption {
          description = "Deprecated. Use CA.Duration and CA.RenewBefore instead";
          type = (types.nullOr types.str);
        };
        "caRotateInterval" = mkOption {
          description = "Deprecated. Use CA.Duration instead";
          type = (types.nullOr types.str);
        };
        "certRotateInterval" = mkOption {
          description = "Deprecated. Use Server.Duration instead";
          type = (types.nullOr types.str);
        };
        "server" = mkOption {
          description = "Server configuration\nCerts are rotated and discarded";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategySelfSignedServer")
          );
        };
      };

      config = {
        "ca" = mkOverride 1002 null;
        "caOverlapInterval" = mkOverride 1002 null;
        "caRotateInterval" = mkOverride 1002 null;
        "certRotateInterval" = mkOverride 1002 null;
        "server" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategySelfSignedCa" = {

      options = {
        "duration" = mkOption {
          description = "The requested 'duration' (i.e. lifetime) of the Certificate.";
          type = (types.nullOr types.str);
        };
        "renewBefore" = mkOption {
          description = "The amount of time before the currently issued certificate's \"notAfter\"\ntime that we will begin to attempt to renew the certificate.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "duration" = mkOverride 1002 null;
        "renewBefore" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecCertificateRotateStrategySelfSignedServer" = {

      options = {
        "duration" = mkOption {
          description = "The requested 'duration' (i.e. lifetime) of the Certificate.";
          type = (types.nullOr types.str);
        };
        "renewBefore" = mkOption {
          description = "The amount of time before the currently issued certificate's \"notAfter\"\ntime that we will begin to attempt to renew the certificate.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "duration" = mkOverride 1002 null;
        "renewBefore" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfiguration" = {

      options = {
        "additionalGuestMemoryOverheadRatio" = mkOption {
          description = "AdditionalGuestMemoryOverheadRatio can be used to increase the virtualization infrastructure\noverhead. This is useful, since the calculation of this overhead is not accurate and cannot\nbe entirely known in advance. The ratio that is being set determines by which factor to increase\nthe overhead calculated by Kubevirt. A higher ratio means that the VMs would be less compromised\nby node pressures, but would mean that fewer VMs could be scheduled to a node.\nIf not set, the default is 1.";
          type = (types.nullOr types.str);
        };
        "apiConfiguration" = mkOption {
          description = "ReloadableComponentConfiguration holds all generic k8s configuration options which can\nbe reloaded by components without requiring a restart.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfiguration"));
        };
        "architectureConfiguration" = mkOption {
          description = "";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfiguration")
          );
        };
        "autoCPULimitNamespaceLabelSelector" = mkOption {
          description = "When set, AutoCPULimitNamespaceLabelSelector will set a CPU limit on virt-launcher for VMIs running inside\nnamespaces that match the label selector.\nThe CPU limit will equal the number of requested vCPUs.\nThis setting does not apply to VMIs with dedicated CPUs.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationAutoCPULimitNamespaceLabelSelector"
            )
          );
        };
        "changedBlockTrackingLabelSelectors" = mkOption {
          description = "ChangedBlockTrackingLabelSelectors defines label selectors. VMs matching these selectors will have changed block tracking enabled.\nEnabling changedBlockTracking is mandatory for performing storage-agnostic backups and incremental backups.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectors"
            )
          );
        };
        "commonInstancetypesDeployment" = mkOption {
          description = "CommonInstancetypesDeployment controls the deployment of common-instancetypes resources";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationCommonInstancetypesDeployment")
          );
        };
        "confidentialCompute" = mkOption {
          description = "QGS configuration for attestation on the Intel TDX Platform";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationConfidentialCompute"));
        };
        "controllerConfiguration" = mkOption {
          description = "ReloadableComponentConfiguration holds all generic k8s configuration options which can\nbe reloaded by components without requiring a restart.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfiguration")
          );
        };
        "cpuModel" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "cpuRequest" = mkOption {
          description = "";
          type = (types.nullOr (types.either types.int types.str));
        };
        "defaultRuntimeClass" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "developerConfiguration" = mkOption {
          description = "DeveloperConfiguration holds developer options";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationDeveloperConfiguration")
          );
        };
        "emulatedMachines" = mkOption {
          description = "Deprecated. Use architectureConfiguration instead.";
          type = (types.nullOr (types.listOf types.str));
        };
        "emulationPolicy" = mkOption {
          description = "EmulationPolicy is the default emulation policy for VMs that do not set\nspec.emulationPolicy. A VM may set a more permissive policy.\n\nValid Options from least to most permissive are:\n- None: Only native-kvm\n- Hardware: Not yet implemented\n- Software: Qemu TCG cross-architecture emulation\nDefault policy is 'None'\n\nThis is an alpha field and should only be configured if the\nfeature-gate CrossArchitectureVirtualization is enabled.\nThis feature is in alpha.";
          type = (
            types.nullOr (
              types.enum [
                "None"
                "Hardware"
                "Software"
              ]
            )
          );
        };
        "evictionStrategy" = mkOption {
          description = "EvictionStrategy defines at the cluster level if the VirtualMachineInstance should be\nmigrated instead of shut-off in case of a node drain. If the VirtualMachineInstance specific\nfield is set it overrides the cluster level one.";
          type = (types.nullOr types.str);
        };
        "handlerConfiguration" = mkOption {
          description = "ReloadableComponentConfiguration holds all generic k8s configuration options which can\nbe reloaded by components without requiring a restart.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfiguration"));
        };
        "hypervisors" = mkOption {
          description = "Hypervisors holds information regarding the hypervisor configurations supported on this cluster.";
          type = (
            types.nullOr (
              coerceAttrsOfSubmodulesToListByKey "kubevirt.io.v1.KubeVirtSpecConfigurationHypervisors" "name" [ ]
            )
          );
          apply = attrsToList;
        };
        "imagePullPolicy" = mkOption {
          description = "The ImagePullPolicy to use for user workload pods and their containers\n(launcher pods, exporter pods, etc.).\nFor KubeVirt infrastructure images, use spec.imagePullPolicy instead.";
          type = (types.nullOr types.str);
        };
        "instancetype" = mkOption {
          description = "Instancetype configuration";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationInstancetype"));
        };
        "ksmConfiguration" = mkOption {
          description = "KSMConfiguration holds the information regarding the enabling the KSM in the nodes (if available).";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationKsmConfiguration"));
        };
        "liveUpdateConfiguration" = mkOption {
          description = "LiveUpdateConfiguration holds defaults for live update features";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationLiveUpdateConfiguration")
          );
        };
        "machineType" = mkOption {
          description = "Deprecated. Use architectureConfiguration instead.";
          type = (types.nullOr types.str);
        };
        "mediatedDevicesConfiguration" = mkOption {
          description = "MediatedDevicesConfiguration holds information about MDEV types to be defined, if available";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationMediatedDevicesConfiguration")
          );
        };
        "memBalloonStatsPeriod" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "migrations" = mkOption {
          description = "MigrationConfiguration holds migration options.\nCan be overridden for specific groups of VMs though migration policies.\nVisit https://kubevirt.io/user-guide/operations/migration_policies/ for more information.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationMigrations"));
        };
        "minCPUModel" = mkOption {
          description = "deprecated";
          type = (types.nullOr types.str);
        };
        "multiIOThreadAutoPolicy" = mkOption {
          description = "MultiIOThreadAutoPolicy, when used in conjunction with SCSIMultiIOThread feature gate, will enable the auto IOThreadPolicy\nto allocate a pool of iothreads (capped at 8 threads) to each virtio-blk disk instead of a single iothread per disk.\nThis setting has no effect unless the SCSIMultiIOThread feature gate is enabled.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationMultiIOThreadAutoPolicy")
          );
        };
        "network" = mkOption {
          description = "NetworkConfiguration holds network options";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationNetwork"));
        };
        "obsoleteCPUModels" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.bool));
        };
        "ovmfPath" = mkOption {
          description = "Deprecated. Use architectureConfiguration instead.";
          type = (types.nullOr types.str);
        };
        "permittedHostDevices" = mkOption {
          description = "PermittedHostDevices holds information about devices allowed for passthrough";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevices"));
        };
        "persistentReservationConfiguration" = mkOption {
          description = "PersistentReservationConfiguration controls the deployment of additional resources required for using SCSI persistent reservation in VMs";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationPersistentReservationConfiguration"
            )
          );
        };
        "roleAggregationStrategy" = mkOption {
          description = "RoleAggregationStrategy controls whether RBAC cluster roles should be aggregated\nto the default Kubernetes roles (admin, edit, view).\nWhen set to \"AggregateToDefault\" (default) or not specified, the aggregate-to-* labels are added to the cluster roles.\nWhen set to \"Manual\", the labels are not added, and roles will not be aggregated to the default roles.\nSetting RoleAggregationStrategy to \"Manual\" requires the OptOutRoleAggregation feature gate\nto be enabled (Beta, enabled by default since v1.9.0).";
          type = (
            types.nullOr (
              types.enum [
                "AggregateToDefault"
                "Manual"
              ]
            )
          );
        };
        "seccompConfiguration" = mkOption {
          description = "SeccompConfiguration holds Seccomp configuration for Kubevirt components";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationSeccompConfiguration"));
        };
        "selinuxLauncherType" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "smbios" = mkOption {
          description = "";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationSmbios"));
        };
        "supportContainerResources" = mkOption {
          description = "SupportContainerResources specifies the resource requirements for various types of supporting containers such as container disks/virtiofs/sidecars and hotplug attachment pods. If omitted a sensible default will be supplied.";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationSupportContainerResources")
            )
          );
        };
        "supportedGuestAgentVersions" = mkOption {
          description = "deprecated";
          type = (types.nullOr (types.listOf types.str));
        };
        "tlsConfiguration" = mkOption {
          description = "TLSConfiguration holds TLS options";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationTlsConfiguration"));
        };
        "virtTemplateDeployment" = mkOption {
          description = "VirtTemplateDeployment controls the deployment of virt-template components";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationVirtTemplateDeployment")
          );
        };
        "virtualMachineInstancesPerNode" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "virtualMachineOptions" = mkOption {
          description = "VirtualMachineOptions holds the cluster level information regarding the virtual machine.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationVirtualMachineOptions"));
        };
        "vmRolloutStrategy" = mkOption {
          description = "VMRolloutStrategy defines how live-updatable fields, like CPU sockets, memory,\ntolerations, and affinity, are propagated from a VM to its VMI.";
          type = (
            types.nullOr (
              types.enum [
                "Stage"
                "LiveUpdate"
              ]
            )
          );
        };
        "vmStateStorageClass" = mkOption {
          description = "VMStateStorageClass is the name of the storage class to use for the PVCs created to preserve VM state, like TPM.";
          type = (types.nullOr types.str);
        };
        "webhookConfiguration" = mkOption {
          description = "ReloadableComponentConfiguration holds all generic k8s configuration options which can\nbe reloaded by components without requiring a restart.";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfiguration"));
        };
      };

      config = {
        "additionalGuestMemoryOverheadRatio" = mkOverride 1002 null;
        "apiConfiguration" = mkOverride 1002 null;
        "architectureConfiguration" = mkOverride 1002 null;
        "autoCPULimitNamespaceLabelSelector" = mkOverride 1002 null;
        "changedBlockTrackingLabelSelectors" = mkOverride 1002 null;
        "commonInstancetypesDeployment" = mkOverride 1002 null;
        "confidentialCompute" = mkOverride 1002 null;
        "controllerConfiguration" = mkOverride 1002 null;
        "cpuModel" = mkOverride 1002 null;
        "cpuRequest" = mkOverride 1002 null;
        "defaultRuntimeClass" = mkOverride 1002 null;
        "developerConfiguration" = mkOverride 1002 null;
        "emulatedMachines" = mkOverride 1002 null;
        "emulationPolicy" = mkOverride 1002 null;
        "evictionStrategy" = mkOverride 1002 null;
        "handlerConfiguration" = mkOverride 1002 null;
        "hypervisors" = mkOverride 1002 null;
        "imagePullPolicy" = mkOverride 1002 null;
        "instancetype" = mkOverride 1002 null;
        "ksmConfiguration" = mkOverride 1002 null;
        "liveUpdateConfiguration" = mkOverride 1002 null;
        "machineType" = mkOverride 1002 null;
        "mediatedDevicesConfiguration" = mkOverride 1002 null;
        "memBalloonStatsPeriod" = mkOverride 1002 null;
        "migrations" = mkOverride 1002 null;
        "minCPUModel" = mkOverride 1002 null;
        "multiIOThreadAutoPolicy" = mkOverride 1002 null;
        "network" = mkOverride 1002 null;
        "obsoleteCPUModels" = mkOverride 1002 null;
        "ovmfPath" = mkOverride 1002 null;
        "permittedHostDevices" = mkOverride 1002 null;
        "persistentReservationConfiguration" = mkOverride 1002 null;
        "roleAggregationStrategy" = mkOverride 1002 null;
        "seccompConfiguration" = mkOverride 1002 null;
        "selinuxLauncherType" = mkOverride 1002 null;
        "smbios" = mkOverride 1002 null;
        "supportContainerResources" = mkOverride 1002 null;
        "supportedGuestAgentVersions" = mkOverride 1002 null;
        "tlsConfiguration" = mkOverride 1002 null;
        "virtTemplateDeployment" = mkOverride 1002 null;
        "virtualMachineInstancesPerNode" = mkOverride 1002 null;
        "virtualMachineOptions" = mkOverride 1002 null;
        "vmRolloutStrategy" = mkOverride 1002 null;
        "vmStateStorageClass" = mkOverride 1002 null;
        "webhookConfiguration" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfiguration" = {

      options = {
        "restClient" = mkOption {
          description = "RestClient can be used to tune certain aspects of the k8s client in use.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfigurationRestClient")
          );
        };
      };

      config = {
        "restClient" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfigurationRestClient" = {

      options = {
        "rateLimiter" = mkOption {
          description = "RateLimiter allows selecting and configuring different rate limiters for the k8s client.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfigurationRestClientRateLimiter"
            )
          );
        };
      };

      config = {
        "rateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfigurationRestClientRateLimiter" = {

      options = {
        "tokenBucketRateLimiter" = mkOption {
          description = "";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfigurationRestClientRateLimiterTokenBucketRateLimiter"
            )
          );
        };
      };

      config = {
        "tokenBucketRateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationApiConfigurationRestClientRateLimiterTokenBucketRateLimiter" =
      {

        options = {
          "burst" = mkOption {
            description = "Maximum burst for throttle.\nIf it's zero, the component default will be used";
            type = types.int;
          };
          "qps" = mkOption {
            description = "QPS indicates the maximum QPS to the apiserver from this client.\nIf it's zero, the component default will be used";
            type = (types.either types.int types.float);
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfiguration" = {

      options = {
        "amd64" = mkOption {
          description = "";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationAmd64")
          );
        };
        "arm64" = mkOption {
          description = "";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationArm64")
          );
        };
        "defaultArchitecture" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "ppc64le" = mkOption {
          description = "Deprecated: ppc64le architecture is no longer supported.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationPpc64le"
            )
          );
        };
        "s390x" = mkOption {
          description = "";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationS390x")
          );
        };
      };

      config = {
        "amd64" = mkOverride 1002 null;
        "arm64" = mkOverride 1002 null;
        "defaultArchitecture" = mkOverride 1002 null;
        "ppc64le" = mkOverride 1002 null;
        "s390x" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationAmd64" = {

      options = {
        "emulatedMachines" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "machineType" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "ovmfPath" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "emulatedMachines" = mkOverride 1002 null;
        "machineType" = mkOverride 1002 null;
        "ovmfPath" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationArm64" = {

      options = {
        "emulatedMachines" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "machineType" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "ovmfPath" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "emulatedMachines" = mkOverride 1002 null;
        "machineType" = mkOverride 1002 null;
        "ovmfPath" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationPpc64le" = {

      options = {
        "emulatedMachines" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "machineType" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "ovmfPath" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "emulatedMachines" = mkOverride 1002 null;
        "machineType" = mkOverride 1002 null;
        "ovmfPath" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationArchitectureConfigurationS390x" = {

      options = {
        "emulatedMachines" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "machineType" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "ovmfPath" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "emulatedMachines" = mkOverride 1002 null;
        "machineType" = mkOverride 1002 null;
        "ovmfPath" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationAutoCPULimitNamespaceLabelSelector" = {

      options = {
        "matchExpressions" = mkOption {
          description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationAutoCPULimitNamespaceLabelSelectorMatchExpressions"
              )
            )
          );
        };
        "matchLabels" = mkOption {
          description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
          type = (types.nullOr (types.attrsOf types.str));
        };
      };

      config = {
        "matchExpressions" = mkOverride 1002 null;
        "matchLabels" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationAutoCPULimitNamespaceLabelSelectorMatchExpressions" = {

      options = {
        "key" = mkOption {
          description = "key is the label key that the selector applies to.";
          type = types.str;
        };
        "operator" = mkOption {
          description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
          type = types.str;
        };
        "values" = mkOption {
          description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
          type = (types.nullOr (types.listOf types.str));
        };
      };

      config = {
        "values" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectors" = {

      options = {
        "namespaceLabelSelector" = mkOption {
          description = "NamespaceSelector will enable changedBlockTracking on all VMs running inside namespaces that match the label selector.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsNamespaceLabelSelector"
            )
          );
        };
        "virtualMachineLabelSelector" = mkOption {
          description = "VirtualMachineSelector will enable changedBlockTracking on all VMs that match the label selector.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsVirtualMachineLabelSelector"
            )
          );
        };
      };

      config = {
        "namespaceLabelSelector" = mkOverride 1002 null;
        "virtualMachineLabelSelector" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsNamespaceLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsNamespaceLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsNamespaceLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsVirtualMachineLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsVirtualMachineLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationChangedBlockTrackingLabelSelectorsVirtualMachineLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationCommonInstancetypesDeployment" = {

      options = {
        "enabled" = mkOption {
          description = "Enabled controls the deployment of common-instancetypes resources, defaults to True.";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "enabled" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationConfidentialCompute" = {

      options = {
        "tdx" = mkOption {
          description = "TDX configuration for attestation on the Intel TDX Platform";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationConfidentialComputeTdx")
          );
        };
      };

      config = {
        "tdx" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationConfidentialComputeTdx" = {

      options = {
        "attestation" = mkOption {
          description = "QGSConfiguration holds QGS configuration";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationConfidentialComputeTdxAttestation"
            )
          );
        };
      };

      config = {
        "attestation" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationConfidentialComputeTdxAttestation" = {

      options = {
        "enforced" = mkOption {
          description = "Indicates whether TDX VM should enforce the existence of QGS (required for attestation) to be scheduled";
          type = (types.nullOr types.bool);
        };
        "qgsSocketPath" = mkOption {
          description = "Socket path pointing to the Quote Generation Service";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "enforced" = mkOverride 1002 null;
        "qgsSocketPath" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfiguration" = {

      options = {
        "restClient" = mkOption {
          description = "RestClient can be used to tune certain aspects of the k8s client in use.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfigurationRestClient"
            )
          );
        };
      };

      config = {
        "restClient" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfigurationRestClient" = {

      options = {
        "rateLimiter" = mkOption {
          description = "RateLimiter allows selecting and configuring different rate limiters for the k8s client.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfigurationRestClientRateLimiter"
            )
          );
        };
      };

      config = {
        "rateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfigurationRestClientRateLimiter" = {

      options = {
        "tokenBucketRateLimiter" = mkOption {
          description = "";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfigurationRestClientRateLimiterTokenBucketRateLimiter"
            )
          );
        };
      };

      config = {
        "tokenBucketRateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationControllerConfigurationRestClientRateLimiterTokenBucketRateLimiter" =
      {

        options = {
          "burst" = mkOption {
            description = "Maximum burst for throttle.\nIf it's zero, the component default will be used";
            type = types.int;
          };
          "qps" = mkOption {
            description = "QPS indicates the maximum QPS to the apiserver from this client.\nIf it's zero, the component default will be used";
            type = (types.either types.int types.float);
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationDeveloperConfiguration" = {

      options = {
        "clusterProfiler" = mkOption {
          description = "Enable the ability to pprof profile KubeVirt control plane";
          type = (types.nullOr types.bool);
        };
        "cpuAllocationRatio" = mkOption {
          description = "For each requested virtual CPU, CPUAllocationRatio defines how much physical CPU to request per VMI\nfrom the hosting node. The value is in fraction of a CPU thread (or core on non-hyperthreaded nodes).\nFor example, a value of 1 means 1 physical CPU thread per VMI CPU thread.\nA value of 100 would be 1% of a physical thread allocated for each requested VMI thread.\nThis option has no effect on VMIs that request dedicated CPUs. More information at:\nhttps://kubevirt.io/user-guide/operations/node_overcommit/#node-cpu-allocation-ratio\nDefaults to 10";
          type = (types.nullOr types.int);
        };
        "disabledFeatureGates" = mkOption {
          description = "DisabledFeatureGates specifies a list of experimental feature gates to disable.\nA feature gate must not appear in both FeatureGates and DisabledFeatureGates.";
          type = (types.nullOr (types.listOf types.str));
        };
        "diskVerification" = mkOption {
          description = "DiskVerification holds container disks verification limits";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationDeveloperConfigurationDiskVerification"
            )
          );
        };
        "featureGates" = mkOption {
          description = "FeatureGates specifies a list of experimental feature gates to enable. Defaults to none.\nA feature gate must not appear in both FeatureGates and DisabledFeatureGates.";
          type = (types.nullOr (types.listOf types.str));
        };
        "logVerbosity" = mkOption {
          description = "LogVerbosity sets log verbosity level of various components";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationDeveloperConfigurationLogVerbosity"
            )
          );
        };
        "memoryOvercommit" = mkOption {
          description = "MemoryOvercommit is the percentage of memory we want to give VMIs compared to the amount\ngiven to its parent pod (virt-launcher). For example, a value of 102 means the VMI will\n\"see\" 2% more memory than its parent pod. Values under 100 are effectively \"undercommits\".\nOvercommits can lead to memory exhaustion, which in turn can lead to crashes. Use carefully.\nDefaults to 100";
          type = (types.nullOr (types.withMinimum 10 types.int));
        };
        "minimumClusterTSCFrequency" = mkOption {
          description = "Allow overriding the automatically determined minimum TSC frequency of the cluster\nand fixate the minimum to this frequency.";
          type = (types.nullOr types.int);
        };
        "minimumReservePVCBytes" = mkOption {
          description = "MinimumReservePVCBytes is the amount of space, in bytes, to leave unused on disks.\nDefaults to 131072 (128KiB)";
          type = (types.nullOr types.int);
        };
        "nodeSelectors" = mkOption {
          description = "NodeSelectors allows restricting VMI creation to nodes that match a set of labels.\nDefaults to none";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "pvcTolerateLessSpaceUpToPercent" = mkOption {
          description = "LessPVCSpaceToleration determines how much smaller, in percentage, disk PVCs are\nallowed to be compared to the requested size (to account for various overheads).\nDefaults to 10";
          type = (types.nullOr types.int);
        };
        "useEmulation" = mkOption {
          description = "UseEmulation can be set to true to allow fallback to software emulation\nin case hardware-assisted emulation is not available. Defaults to false";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "clusterProfiler" = mkOverride 1002 null;
        "cpuAllocationRatio" = mkOverride 1002 null;
        "disabledFeatureGates" = mkOverride 1002 null;
        "diskVerification" = mkOverride 1002 null;
        "featureGates" = mkOverride 1002 null;
        "logVerbosity" = mkOverride 1002 null;
        "memoryOvercommit" = mkOverride 1002 null;
        "minimumClusterTSCFrequency" = mkOverride 1002 null;
        "minimumReservePVCBytes" = mkOverride 1002 null;
        "nodeSelectors" = mkOverride 1002 null;
        "pvcTolerateLessSpaceUpToPercent" = mkOverride 1002 null;
        "useEmulation" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationDeveloperConfigurationDiskVerification" = {

      options = {
        "memoryLimit" = mkOption {
          description = "";
          type = (types.either types.int types.str);
        };
      };

      config = { };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationDeveloperConfigurationLogVerbosity" = {

      options = {
        "nodeVerbosity" = mkOption {
          description = "NodeVerbosity represents a map of node names to specific log verbosity levels.\nAllows overriding verbosity on specific nodes without altering cluster-wide settings.\nChanges take effect on the fly without triggering a pod restart.";
          type = (types.nullOr (types.attrsOf types.int));
        };
        "virtAPI" = mkOption {
          description = "VirtAPI specifies the log verbosity level for the virt-api deployment.\nA higher value increases the amount of logged information.\nChanges take effect on the fly without triggering a pod restart.\nDefault: 2. Levels up to 9 produce progressively more detailed logs.";
          type = (types.nullOr types.int);
        };
        "virtController" = mkOption {
          description = "VirtController specifies the log verbosity level for the virt-controller deployment.\nA higher value increases the amount of logged information.\nChanges take effect on the fly without triggering a pod restart.\nDefault: 2. Levels up to 9 produce progressively more detailed logs.";
          type = (types.nullOr types.int);
        };
        "virtHandler" = mkOption {
          description = "VirtHandler specifies the log verbosity level for the virt-handler DaemonSet.\nA higher value increases the amount of logged information.\nChanges take effect on the fly without triggering a pod restart.\nDefault: 2. Levels up to 9 produce progressively more detailed logs.";
          type = (types.nullOr types.int);
        };
        "virtLauncher" = mkOption {
          description = "VirtLauncher specifies the log verbosity level for virt-launcher pods managing VMI workloads.\nA higher value increases the amount of logged information.\nChanges apply to newly created virt-launcher pods. Existing pods retain their original verbosity.\nDefault: 2. Levels up to 9 produce progressively more detailed logs.";
          type = (types.nullOr types.int);
        };
        "virtOperator" = mkOption {
          description = "VirtOperator specifies the log verbosity level for the virt-operator deployment.\nA higher value increases the amount of logged information.\nChanges take effect on the fly without triggering a pod restart.\nDefault: 2. Levels up to 9 produce progressively more detailed logs.";
          type = (types.nullOr types.int);
        };
        "virtSynchronizationController" = mkOption {
          description = "VirtSynchronizationController specifies the log verbosity level for the virt-synchronization-controller component.\nA higher value increases the amount of logged information.\nChanges take effect on the fly without triggering a pod restart.\nDefault: 2. Levels up to 9 produce progressively more detailed logs.";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "nodeVerbosity" = mkOverride 1002 null;
        "virtAPI" = mkOverride 1002 null;
        "virtController" = mkOverride 1002 null;
        "virtHandler" = mkOverride 1002 null;
        "virtLauncher" = mkOverride 1002 null;
        "virtOperator" = mkOverride 1002 null;
        "virtSynchronizationController" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfiguration" = {

      options = {
        "restClient" = mkOption {
          description = "RestClient can be used to tune certain aspects of the k8s client in use.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfigurationRestClient")
          );
        };
      };

      config = {
        "restClient" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfigurationRestClient" = {

      options = {
        "rateLimiter" = mkOption {
          description = "RateLimiter allows selecting and configuring different rate limiters for the k8s client.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfigurationRestClientRateLimiter"
            )
          );
        };
      };

      config = {
        "rateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfigurationRestClientRateLimiter" = {

      options = {
        "tokenBucketRateLimiter" = mkOption {
          description = "";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfigurationRestClientRateLimiterTokenBucketRateLimiter"
            )
          );
        };
      };

      config = {
        "tokenBucketRateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationHandlerConfigurationRestClientRateLimiterTokenBucketRateLimiter" =
      {

        options = {
          "burst" = mkOption {
            description = "Maximum burst for throttle.\nIf it's zero, the component default will be used";
            type = types.int;
          };
          "qps" = mkOption {
            description = "QPS indicates the maximum QPS to the apiserver from this client.\nIf it's zero, the component default will be used";
            type = (types.either types.int types.float);
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationHypervisors" = {

      options = {
        "name" = mkOption {
          description = "Name is the name of the hypervisor.\nSupported values are: \"kvm\", \"hyperv-direct\".";
          type = (
            types.nullOr (
              types.enum [
                "kvm"
                "hyperv-direct"
              ]
            )
          );
        };
      };

      config = {
        "name" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationInstancetype" = {

      options = {
        "referencePolicy" = mkOption {
          description = "ReferencePolicy defines how an instance type or preference should be referenced by the VM after submission, supported values are:\nreference (default) - Where a copy of the original object is stashed in a ControllerRevision and referenced by the VM.\nexpand - Where the instance type or preference are expanded into the VM if no revisionNames have been populated.\nexpandAll - Where the instance type or preference are expanded into the VM regardless of revisionNames previously being populated.";
          type = (
            types.nullOr (
              types.enum [
                "reference"
                "expand"
                "expandAll"
              ]
            )
          );
        };
      };

      config = {
        "referencePolicy" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationKsmConfiguration" = {

      options = {
        "nodeLabelSelector" = mkOption {
          description = "NodeLabelSelector is a selector that filters in which nodes the KSM will be enabled.\nEmpty NodeLabelSelector will enable ksm for every node.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationKsmConfigurationNodeLabelSelector"
            )
          );
        };
      };

      config = {
        "nodeLabelSelector" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationKsmConfigurationNodeLabelSelector" = {

      options = {
        "matchExpressions" = mkOption {
          description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationKsmConfigurationNodeLabelSelectorMatchExpressions"
              )
            )
          );
        };
        "matchLabels" = mkOption {
          description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
          type = (types.nullOr (types.attrsOf types.str));
        };
      };

      config = {
        "matchExpressions" = mkOverride 1002 null;
        "matchLabels" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationKsmConfigurationNodeLabelSelectorMatchExpressions" = {

      options = {
        "key" = mkOption {
          description = "key is the label key that the selector applies to.";
          type = types.str;
        };
        "operator" = mkOption {
          description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
          type = types.str;
        };
        "values" = mkOption {
          description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
          type = (types.nullOr (types.listOf types.str));
        };
      };

      config = {
        "values" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationLiveUpdateConfiguration" = {

      options = {
        "maxCpuSockets" = mkOption {
          description = "MaxCpuSockets provides a MaxSockets value for VMs that do not provide their own.\nFor VMs with more sockets than maximum the MaxSockets will be set to equal number of sockets.";
          type = (types.nullOr types.int);
        };
        "maxGuest" = mkOption {
          description = "MaxGuest defines the maximum amount memory that can be allocated\nto the guest using hotplug.";
          type = (types.nullOr (types.either types.int types.str));
        };
        "maxHotplugRatio" = mkOption {
          description = "MaxHotplugRatio is the ratio used to define the max amount\nof a hotplug resource that can be made available to a VM\nwhen the specific Max* setting is not defined (MaxCpuSockets, MaxGuest)\nExample: VM is configured with 512Mi of guest memory, if MaxGuest is not\ndefined and MaxHotplugRatio is 2 then MaxGuest = 1Gi\ndefaults to 4";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "maxCpuSockets" = mkOverride 1002 null;
        "maxGuest" = mkOverride 1002 null;
        "maxHotplugRatio" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationMediatedDevicesConfiguration" = {

      options = {
        "enabled" = mkOption {
          description = "Enable the creation and removal of mediated devices by virt-handler\nReplaces the deprecated DisableMDEVConfiguration feature gate\nDefaults to true";
          type = (types.nullOr types.bool);
        };
        "mediatedDeviceTypes" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "mediatedDevicesTypes" = mkOption {
          description = "Deprecated. Use mediatedDeviceTypes instead.";
          type = (types.nullOr (types.listOf types.str));
        };
        "nodeMediatedDeviceTypes" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationMediatedDevicesConfigurationNodeMediatedDeviceTypes"
              )
            )
          );
        };
      };

      config = {
        "enabled" = mkOverride 1002 null;
        "mediatedDeviceTypes" = mkOverride 1002 null;
        "mediatedDevicesTypes" = mkOverride 1002 null;
        "nodeMediatedDeviceTypes" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationMediatedDevicesConfigurationNodeMediatedDeviceTypes" = {

      options = {
        "mediatedDeviceTypes" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "mediatedDevicesTypes" = mkOption {
          description = "Deprecated. Use mediatedDeviceTypes instead.";
          type = (types.nullOr (types.listOf types.str));
        };
        "nodeSelector" = mkOption {
          description = "NodeSelector is a selector which must be true for the vmi to fit on a node.\nSelector which must match a node's labels for the vmi to be scheduled on that node.\nMore info: https://kubernetes.io/docs/concepts/configuration/assign-pod-node/";
          type = (types.attrsOf types.str);
        };
      };

      config = {
        "mediatedDeviceTypes" = mkOverride 1002 null;
        "mediatedDevicesTypes" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationMigrations" = {

      options = {
        "allowAutoConverge" = mkOption {
          description = "AllowAutoConverge allows the platform to compromise performance/availability of VMIs to\nguarantee successful VMI live migrations. Defaults to false";
          type = (types.nullOr types.bool);
        };
        "allowPostCopy" = mkOption {
          description = "AllowPostCopy enables post-copy live migrations. Such migrations allow even the busiest VMIs\nto successfully live-migrate. However, events like a network failure can cause a VMI crash.\nIf set to true, migrations will still start in pre-copy, but switch to post-copy when\nCompletionTimeoutPerGiB triggers. Defaults to false";
          type = (types.nullOr types.bool);
        };
        "allowWorkloadDisruption" = mkOption {
          description = "AllowWorkloadDisruption indicates that the migration shouldn't be\ncanceled after acceptableCompletionTime is exceeded. Instead, if\npermitted, migration will be switched to post-copy or the VMI will be\npaused to allow the migration to complete";
          type = (types.nullOr types.bool);
        };
        "bandwidthPerMigration" = mkOption {
          description = "BandwidthPerMigration limits the amount of network bandwidth live migrations are allowed to use.\nThe value is in quantity per second. Defaults to 0 (no limit)";
          type = (types.nullOr (types.either types.int types.str));
        };
        "completionTimeoutPerGiB" = mkOption {
          description = "CompletionTimeoutPerGiB is the maximum number of seconds per GiB a migration is allowed to take.\nIf the timeout is reached, the migration will be either paused, switched\nto post-copy or cancelled depending on other settings. Defaults to 150";
          type = (types.nullOr types.int);
        };
        "crossClusterNetwork" = mkOption {
          description = "CrossClusterNetwork is the name of the CNI network used for synchronization-controller\npeer traffic when decentralizedLiveMigrationDatapath is Proxy. When set, sync controllers\nattach to this network as crosscluster0 and bind the sync gRPC port only there.\nWhen omitted with Proxy, peer traffic uses the pod network. Must not be set when\ndecentralizedLiveMigrationDatapath is Direct (or unset).";
          type = (types.nullOr types.str);
        };
        "decentralizedLiveMigrationDatapath" = mkOption {
          description = "DecentralizedLiveMigrationDatapath selects how live-migration traffic moves for\ndecentralized live migrations (cross-namespace or cross-cluster).\nDirect (default when unset): no synchronization-controller migration-data proxy.\nProxy: sync controllers proxy migration traffic on a single gRPC port.\nRequires the CrossClusterMigrationProxy feature gate while Alpha.";
          type = (types.nullOr types.str);
        };
        "disableTLS" = mkOption {
          description = "DisableTLS disables both TLS encryption and mutual TLS authentication\non the migration proxy when set to true. This removes all cryptographic\nprotection from the migration data stream.\nWhen disabled, implement network-level access controls to restrict\nmigration traffic to trusted sources only.\nDefaults to false.";
          type = (types.nullOr types.bool);
        };
        "matchSELinuxLevelOnMigration" = mkOption {
          description = "By default, the SELinux level of target virt-launcher pods is forced to the level of the source virt-launcher.\nWhen set to true, MatchSELinuxLevelOnMigration lets the CRI auto-assign a random level to the target.\nThat will ensure the target virt-launcher doesn't share categories with another pod on the node.\nHowever, migrations will fail when using RWX volumes that don't automatically deal with SELinux levels.";
          type = (types.nullOr types.bool);
        };
        "maxDowntimeMs" = mkOption {
          description = "MaxDowntimeMs specifies the maximum tolerable downtime (in milliseconds) during switchover.\nDefaults to 900";
          type = (types.nullOr (types.withMaximum 2000000 (types.withMinimum 1 types.int)));
        };
        "network" = mkOption {
          description = "Network is the name of the CNI network to use for live migrations. By default, migrations go\nthrough the pod network. When decentralizedLiveMigrationDatapath is Proxy, this network is\nalso used for virt-handler ↔ synchronization-controller migration listeners (omit = pod IP).\nIf set with Proxy, synchronization controllers require the migration0 interface at startup\nand will fail to start if it is missing.";
          type = (types.nullOr types.str);
        };
        "nodeDrainTaintKey" = mkOption {
          description = "NodeDrainTaintKey defines the taint key that indicates a node should be drained.\nNote: this option relies on the deprecated node taint feature. Default: kubevirt.io/drain";
          type = (types.nullOr types.str);
        };
        "parallelMigrationsPerCluster" = mkOption {
          description = "ParallelMigrationsPerCluster is the total number of concurrent live migrations\nallowed cluster-wide. Defaults to 5";
          type = (types.nullOr types.int);
        };
        "parallelOutboundMigrationsPerNode" = mkOption {
          description = "ParallelOutboundMigrationsPerNode is the maximum number of concurrent outgoing live migrations\nallowed per node. Defaults to 2";
          type = (types.nullOr types.int);
        };
        "progressTimeout" = mkOption {
          description = "ProgressTimeout is the maximum number of seconds a live migration is allowed to make no progress.\nHitting this timeout means a migration transferred 0 data for that many seconds. The migration is\nthen considered stuck and therefore cancelled. Defaults to 150";
          type = (types.nullOr types.int);
        };
        "unsafeMigrationOverride" = mkOption {
          description = "UnsafeMigrationOverride allows live migrations to occur even if the compatibility check\nindicates the migration will be unsafe to the guest. Defaults to false";
          type = (types.nullOr types.bool);
        };
        "utilityVolumesTimeout" = mkOption {
          description = "UtilityVolumesTimeout is the maximum number of seconds a migration can wait in Pending state\nfor utility volumes to be detached. If utility volumes are still present after this timeout,\nthe migration will be marked as Failed. Defaults to 150";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "allowAutoConverge" = mkOverride 1002 null;
        "allowPostCopy" = mkOverride 1002 null;
        "allowWorkloadDisruption" = mkOverride 1002 null;
        "bandwidthPerMigration" = mkOverride 1002 null;
        "completionTimeoutPerGiB" = mkOverride 1002 null;
        "crossClusterNetwork" = mkOverride 1002 null;
        "decentralizedLiveMigrationDatapath" = mkOverride 1002 null;
        "disableTLS" = mkOverride 1002 null;
        "matchSELinuxLevelOnMigration" = mkOverride 1002 null;
        "maxDowntimeMs" = mkOverride 1002 null;
        "network" = mkOverride 1002 null;
        "nodeDrainTaintKey" = mkOverride 1002 null;
        "parallelMigrationsPerCluster" = mkOverride 1002 null;
        "parallelOutboundMigrationsPerNode" = mkOverride 1002 null;
        "progressTimeout" = mkOverride 1002 null;
        "unsafeMigrationOverride" = mkOverride 1002 null;
        "utilityVolumesTimeout" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationMultiIOThreadAutoPolicy" = {

      options = {
        "enabled" = mkOption {
          description = "Enabled configures the auto IOThreadsPolicy to allocate multiple iothreads to virtio-blk disks. Defaults to false.\nRequires SCSIMultiIOThread feature gate to be enabled.";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "enabled" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationNetwork" = {

      options = {
        "binding" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.attrs));
        };
        "defaultNetworkInterface" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "permitBridgeInterfaceOnPodNetwork" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
        "permitSlirpInterface" = mkOption {
          description = "DeprecatedPermitSlirpInterface is an alias for the deprecated PermitSlirpInterface.\nDeprecated: Removed in v1.3.";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "binding" = mkOverride 1002 null;
        "defaultNetworkInterface" = mkOverride 1002 null;
        "permitBridgeInterfaceOnPodNetwork" = mkOverride 1002 null;
        "permitSlirpInterface" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevices" = {

      options = {
        "mediatedDevices" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesMediatedDevices"
              )
            )
          );
        };
        "pciHostDevices" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesPciHostDevices"
              )
            )
          );
        };
        "usb" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesUsb")
            )
          );
        };
      };

      config = {
        "mediatedDevices" = mkOverride 1002 null;
        "pciHostDevices" = mkOverride 1002 null;
        "usb" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesMediatedDevices" = {

      options = {
        "externalResourceProvider" = mkOption {
          description = "";
          type = (types.nullOr types.bool);
        };
        "mdevNameSelector" = mkOption {
          description = "";
          type = types.str;
        };
        "resourceName" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = {
        "externalResourceProvider" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesPciHostDevices" = {

      options = {
        "externalResourceProvider" = mkOption {
          description = "If true, KubeVirt will leave the allocation and monitoring to an\nexternal device plugin";
          type = (types.nullOr types.bool);
        };
        "pciVendorSelector" = mkOption {
          description = "The vendor_id:product_id tuple of the PCI device";
          type = types.str;
        };
        "resourceName" = mkOption {
          description = "The name of the resource that is representing the device. Exposed by\na device plugin and requested by VMs. Typically of the form\nvendor.com/product_name";
          type = types.str;
        };
      };

      config = {
        "externalResourceProvider" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesUsb" = {

      options = {
        "externalResourceProvider" = mkOption {
          description = "If true, KubeVirt will leave the allocation and monitoring to an\nexternal device plugin";
          type = (types.nullOr types.bool);
        };
        "resourceName" = mkOption {
          description = "Identifies the list of USB host devices.\ne.g: kubevirt.io/storage, kubevirt.io/bootable-usb, etc";
          type = types.str;
        };
        "selectors" = mkOption {
          description = "";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesUsbSelectors"
              )
            )
          );
        };
      };

      config = {
        "externalResourceProvider" = mkOverride 1002 null;
        "selectors" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationPermittedHostDevicesUsbSelectors" = {

      options = {
        "product" = mkOption {
          description = "";
          type = types.str;
        };
        "vendor" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = { };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationPersistentReservationConfiguration" = {

      options = {
        "enabled" = mkOption {
          description = "Enabled controls the deployment of additional resources like the pr-helper container\nfor enabling the use of the SCSI persistent reservation VMs, defaults to False.";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "enabled" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationSeccompConfiguration" = {

      options = {
        "virtualMachineInstanceProfile" = mkOption {
          description = "VirtualMachineInstanceProfile defines what profile should be used with virt-launcher. Defaults to none";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationSeccompConfigurationVirtualMachineInstanceProfile"
            )
          );
        };
      };

      config = {
        "virtualMachineInstanceProfile" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationSeccompConfigurationVirtualMachineInstanceProfile" = {

      options = {
        "customProfile" = mkOption {
          description = "CustomProfile allows to request arbitrary profile for virt-launcher";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationSeccompConfigurationVirtualMachineInstanceProfileCustomProfile"
            )
          );
        };
      };

      config = {
        "customProfile" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationSeccompConfigurationVirtualMachineInstanceProfileCustomProfile" =
      {

        options = {
          "localhostProfile" = mkOption {
            description = "";
            type = (types.nullOr types.str);
          };
          "runtimeDefaultProfile" = mkOption {
            description = "";
            type = (types.nullOr types.bool);
          };
        };

        config = {
          "localhostProfile" = mkOverride 1002 null;
          "runtimeDefaultProfile" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecConfigurationSmbios" = {

      options = {
        "family" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "manufacturer" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "product" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "sku" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "version" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "family" = mkOverride 1002 null;
        "manufacturer" = mkOverride 1002 null;
        "product" = mkOverride 1002 null;
        "sku" = mkOverride 1002 null;
        "version" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationSupportContainerResources" = {

      options = {
        "resources" = mkOption {
          description = "ResourceRequirementsWithoutClaims describes the compute resource requirements.\nThis struct was taken from the k8s.ResourceRequirements and cleaned up the 'Claims' field.";
          type = (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationSupportContainerResourcesResources");
        };
        "type" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = { };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationSupportContainerResourcesResources" = {

      options = {
        "limits" = mkOption {
          description = "Limits describes the maximum amount of compute resources allowed.\nMore info: https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/";
          type = (types.nullOr (types.attrsOf (types.either types.int types.str)));
        };
        "requests" = mkOption {
          description = "Requests describes the minimum amount of compute resources required.\nIf Requests is omitted for a container, it defaults to Limits if that is explicitly specified,\notherwise to an implementation-defined value. Requests cannot exceed Limits.\nMore info: https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/";
          type = (types.nullOr (types.attrsOf (types.either types.int types.str)));
        };
      };

      config = {
        "limits" = mkOverride 1002 null;
        "requests" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationTlsConfiguration" = {

      options = {
        "ciphers" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "groups" = mkOption {
          description = "Groups defines the set of allowed TLS supported groups (elliptic curves)\non all TLS server endpoints. Group names follow the IANA TLS Supported\nGroups registry (e.g. X25519, secp256r1, X25519MLKEM768). Unrecognised\nnames are silently ignored at TLS setup time, so an older component\ntolerates group names added in a newer release. When empty or when the\nTLSGroupPreferences feature gate is disabled, Go's default curve\npreferences apply.\nMaxItems bounds the CEL cost estimate for the exists() validation rule\non TLSConfiguration; without it the CRD is rejected at creation time.";
          type = (types.nullOr (types.listOf types.str));
        };
        "minTLSVersion" = mkOption {
          description = "MinTLSVersion is a way to specify the minimum protocol version that is acceptable for TLS connections.\nProtocol versions are based on the following most common TLS configurations:\n\n  https://ssl-config.mozilla.org/\n\nNote that SSLv3.0 is not a supported protocol version due to well known\nvulnerabilities such as POODLE: https://en.wikipedia.org/wiki/POODLE";
          type = (
            types.nullOr (
              types.enum [
                "VersionTLS10"
                "VersionTLS11"
                "VersionTLS12"
                "VersionTLS13"
              ]
            )
          );
        };
      };

      config = {
        "ciphers" = mkOverride 1002 null;
        "groups" = mkOverride 1002 null;
        "minTLSVersion" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationVirtTemplateDeployment" = {

      options = {
        "enabled" = mkOption {
          description = "Enabled controls the deployment of virt-template resources, defaults to True when feature gate is enabled.";
          type = (types.nullOr types.bool);
        };
      };

      config = {
        "enabled" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationVirtualMachineOptions" = {

      options = {
        "disableFreePageReporting" = mkOption {
          description = "DisableFreePageReporting disable the free page reporting of\nmemory balloon device https://libvirt.org/formatdomain.html#memory-balloon-device.\nThis will have effect only if AutoattachMemBalloon is not false and the vmi is not\nrequesting any high performance feature (dedicatedCPU/realtime/hugePages), in which free page reporting is always disabled.";
          type = (types.nullOr types.attrs);
        };
        "disableSerialConsoleLog" = mkOption {
          description = "DisableSerialConsoleLog disables logging the auto-attached default serial console.\nIf not set, serial console logs will be written to a file and then streamed from a container named 'guest-console-log'.\nThe value can be individually overridden for each VM, not relevant if AutoattachSerialConsole is disabled.";
          type = (types.nullOr types.attrs);
        };
      };

      config = {
        "disableFreePageReporting" = mkOverride 1002 null;
        "disableSerialConsoleLog" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfiguration" = {

      options = {
        "restClient" = mkOption {
          description = "RestClient can be used to tune certain aspects of the k8s client in use.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfigurationRestClient")
          );
        };
      };

      config = {
        "restClient" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfigurationRestClient" = {

      options = {
        "rateLimiter" = mkOption {
          description = "RateLimiter allows selecting and configuring different rate limiters for the k8s client.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfigurationRestClientRateLimiter"
            )
          );
        };
      };

      config = {
        "rateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfigurationRestClientRateLimiter" = {

      options = {
        "tokenBucketRateLimiter" = mkOption {
          description = "";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfigurationRestClientRateLimiterTokenBucketRateLimiter"
            )
          );
        };
      };

      config = {
        "tokenBucketRateLimiter" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecConfigurationWebhookConfigurationRestClientRateLimiterTokenBucketRateLimiter" =
      {

        options = {
          "burst" = mkOption {
            description = "Maximum burst for throttle.\nIf it's zero, the component default will be used";
            type = types.int;
          };
          "qps" = mkOption {
            description = "QPS indicates the maximum QPS to the apiserver from this client.\nIf it's zero, the component default will be used";
            type = (types.either types.int types.float);
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecCustomizeComponents" = {

      options = {
        "flags" = mkOption {
          description = "Configure the value used for deployment and daemonset resources";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecCustomizeComponentsFlags"));
        };
        "patches" = mkOption {
          description = "";
          type = (
            types.nullOr (types.listOf (submoduleOf "kubevirt.io.v1.KubeVirtSpecCustomizeComponentsPatches"))
          );
        };
      };

      config = {
        "flags" = mkOverride 1002 null;
        "patches" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecCustomizeComponentsFlags" = {

      options = {
        "api" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "controller" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "handler" = mkOption {
          description = "";
          type = (types.nullOr (types.attrsOf types.str));
        };
      };

      config = {
        "api" = mkOverride 1002 null;
        "controller" = mkOverride 1002 null;
        "handler" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecCustomizeComponentsPatches" = {

      options = {
        "patch" = mkOption {
          description = "";
          type = types.str;
        };
        "resourceName" = mkOption {
          description = "";
          type = (types.withMinLength 1 types.str);
        };
        "resourceType" = mkOption {
          description = "";
          type = (types.withMinLength 1 types.str);
        };
        "type" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = { };

    };
    "kubevirt.io.v1.KubeVirtSpecImagePullSecrets" = {

      options = {
        "name" = mkOption {
          description = "Name of the referent.\nThis field is effectively required, but due to backwards compatibility is\nallowed to be empty. Instances of this type with an empty value here are\nalmost certainly wrong.\nMore info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "name" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfra" = {

      options = {
        "nodePlacement" = mkOption {
          description = "nodePlacement describes scheduling configuration for specific\nKubeVirt components";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacement"));
        };
        "replicas" = mkOption {
          description = "replicas indicates how many replicas should be created for each KubeVirt infrastructure\ncomponent (like virt-api or virt-controller). Defaults to 2.\nWARNING: this is an advanced feature that prevents auto-scaling for core kubevirt components. Please use with caution!";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "nodePlacement" = mkOverride 1002 null;
        "replicas" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacement" = {

      options = {
        "affinity" = mkOption {
          description = "affinity enables pod affinity/anti-affinity placement expanding the types of constraints\nthat can be expressed with nodeSelector.\naffinity is going to be applied to the relevant kind of pods in parallel with nodeSelector\nSee https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#affinity-and-anti-affinity";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinity"));
        };
        "nodeSelector" = mkOption {
          description = "nodeSelector is the node selector applied to the relevant kind of pods\nIt specifies a map of key-value pairs: for the pod to be eligible to run on a node,\nthe node must have each of the indicated key-value pairs as labels\n(it can have additional labels as well).\nSee https://kubernetes.io/docs/concepts/configuration/assign-pod-node/#nodeselector";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "tolerations" = mkOption {
          description = "tolerations is a list of tolerations applied to the relevant kind of pods\nSee https://kubernetes.io/docs/concepts/configuration/taint-and-toleration/ for more info.\nThese are additional tolerations other than default ones.";
          type = (
            types.nullOr (types.listOf (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementTolerations"))
          );
        };
      };

      config = {
        "affinity" = mkOverride 1002 null;
        "nodeSelector" = mkOverride 1002 null;
        "tolerations" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinity" = {

      options = {
        "nodeAffinity" = mkOption {
          description = "Describes node affinity scheduling rules for the pod.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinity")
          );
        };
        "podAffinity" = mkOption {
          description = "Describes pod affinity scheduling rules (e.g. co-locate this pod in the same node, zone, etc. as some other pod(s)).";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinity")
          );
        };
        "podAntiAffinity" = mkOption {
          description = "Describes pod anti-affinity scheduling rules (e.g. avoid putting this pod in the same node, zone, etc. as some other pod(s)).";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinity")
          );
        };
      };

      config = {
        "nodeAffinity" = mkOverride 1002 null;
        "podAffinity" = mkOverride 1002 null;
        "podAntiAffinity" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and adding\n\"weight\" to the sum if the node matches the corresponding matchExpressions; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to an update), the system\nmay or may not try to eventually evict the pod from its node.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecution"
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "preference" = mkOption {
            description = "A node selector term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreference"
            );
          };
          "weight" = mkOption {
            description = "Weight associated with matching the corresponding nodeSelectorTerm, in the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreference" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "A list of node selector requirements by node's labels.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchExpressions"
                )
              )
            );
          };
          "matchFields" = mkOption {
            description = "A list of node selector requirements by node's fields.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchFields"
                )
              )
            );
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchFields" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchFields" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "nodeSelectorTerms" = mkOption {
            description = "Required. A list of node selector terms. The terms are ORed.";
            type = (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTerms"
              )
            );
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTerms" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "A list of node selector requirements by node's labels.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchExpressions"
                )
              )
            );
          };
          "matchFields" = mkOption {
            description = "A list of node selector requirements by node's fields.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchFields"
                )
              )
            );
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchFields" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchFields" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and adding\n\"weight\" to the sum if the node has pods which matches the corresponding podAffinityTerm; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to a pod label update), the\nsystem may or may not try to eventually evict the pod from its node.\nWhen there are multiple elements, the lists of nodes corresponding to each\npodAffinityTerm are intersected, i.e. all terms must be satisfied.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "podAffinityTerm" = mkOption {
            description = "Required. A pod affinity term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm"
            );
          };
          "weight" = mkOption {
            description = "weight associated with matching the corresponding podAffinityTerm,\nin the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe anti-affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling anti-affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and subtracting\n\"weight\" from the sum if the node has pods which matches the corresponding podAffinityTerm; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the anti-affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the anti-affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to a pod label update), the\nsystem may or may not try to eventually evict the pod from its node.\nWhen there are multiple elements, the lists of nodes corresponding to each\npodAffinityTerm are intersected, i.e. all terms must be satisfied.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "podAffinityTerm" = mkOption {
            description = "Required. A pod affinity term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm"
            );
          };
          "weight" = mkOption {
            description = "weight associated with matching the corresponding podAffinityTerm,\nin the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecInfraNodePlacementTolerations" = {

      options = {
        "effect" = mkOption {
          description = "Effect indicates the taint effect to match. Empty means match all taint effects.\nWhen specified, allowed values are NoSchedule, PreferNoSchedule and NoExecute.";
          type = (types.nullOr types.str);
        };
        "key" = mkOption {
          description = "Key is the taint key that the toleration applies to. Empty means match all taint keys.\nIf the key is empty, operator must be Exists; this combination means to match all values and all keys.";
          type = (types.nullOr types.str);
        };
        "operator" = mkOption {
          description = "Operator represents a key's relationship to the value.\nValid operators are Exists, Equal, Lt, and Gt. Defaults to Equal.\nExists is equivalent to wildcard for value, so that a pod can\ntolerate all taints of a particular category.\nLt and Gt perform numeric comparisons (requires feature gate TaintTolerationComparisonOperators).";
          type = (types.nullOr types.str);
        };
        "tolerationSeconds" = mkOption {
          description = "TolerationSeconds represents the period of time the toleration (which must be\nof effect NoExecute, otherwise this field is ignored) tolerates the taint. By default,\nit is not set, which means tolerate the taint forever (do not evict). Zero and\nnegative values will be treated as 0 (evict immediately) by the system.";
          type = (types.nullOr types.int);
        };
        "value" = mkOption {
          description = "Value is the taint value the toleration matches to.\nIf the operator is Exists, the value should be empty, otherwise just a regular string.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "effect" = mkOverride 1002 null;
        "key" = mkOverride 1002 null;
        "operator" = mkOverride 1002 null;
        "tolerationSeconds" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacement" = {

      options = {
        "nodePlacement" = mkOption {
          description = "nodePlacement describes scheduling configuration for specific\nKubeVirt components";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacement")
          );
        };
        "replicas" = mkOption {
          description = "replicas indicates how many replicas should be created for each KubeVirt infrastructure\ncomponent (like virt-api or virt-controller). Defaults to 2.\nWARNING: this is an advanced feature that prevents auto-scaling for core kubevirt components. Please use with caution!";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "nodePlacement" = mkOverride 1002 null;
        "replicas" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacement" = {

      options = {
        "affinity" = mkOption {
          description = "affinity enables pod affinity/anti-affinity placement expanding the types of constraints\nthat can be expressed with nodeSelector.\naffinity is going to be applied to the relevant kind of pods in parallel with nodeSelector\nSee https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#affinity-and-anti-affinity";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinity"
            )
          );
        };
        "nodeSelector" = mkOption {
          description = "nodeSelector is the node selector applied to the relevant kind of pods\nIt specifies a map of key-value pairs: for the pod to be eligible to run on a node,\nthe node must have each of the indicated key-value pairs as labels\n(it can have additional labels as well).\nSee https://kubernetes.io/docs/concepts/configuration/assign-pod-node/#nodeselector";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "tolerations" = mkOption {
          description = "tolerations is a list of tolerations applied to the relevant kind of pods\nSee https://kubernetes.io/docs/concepts/configuration/taint-and-toleration/ for more info.\nThese are additional tolerations other than default ones.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementTolerations"
              )
            )
          );
        };
      };

      config = {
        "affinity" = mkOverride 1002 null;
        "nodeSelector" = mkOverride 1002 null;
        "tolerations" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinity" = {

      options = {
        "nodeAffinity" = mkOption {
          description = "Describes node affinity scheduling rules for the pod.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinity"
            )
          );
        };
        "podAffinity" = mkOption {
          description = "Describes pod affinity scheduling rules (e.g. co-locate this pod in the same node, zone, etc. as some other pod(s)).";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinity"
            )
          );
        };
        "podAntiAffinity" = mkOption {
          description = "Describes pod anti-affinity scheduling rules (e.g. avoid putting this pod in the same node, zone, etc. as some other pod(s)).";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinity"
            )
          );
        };
      };

      config = {
        "nodeAffinity" = mkOverride 1002 null;
        "podAffinity" = mkOverride 1002 null;
        "podAntiAffinity" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and adding\n\"weight\" to the sum if the node matches the corresponding matchExpressions; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to an update), the system\nmay or may not try to eventually evict the pod from its node.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecution"
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "preference" = mkOption {
            description = "A node selector term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreference"
            );
          };
          "weight" = mkOption {
            description = "Weight associated with matching the corresponding nodeSelectorTerm, in the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreference" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "A list of node selector requirements by node's labels.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchExpressions"
                )
              )
            );
          };
          "matchFields" = mkOption {
            description = "A list of node selector requirements by node's fields.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchFields"
                )
              )
            );
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchFields" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchFields" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "nodeSelectorTerms" = mkOption {
            description = "Required. A list of node selector terms. The terms are ORed.";
            type = (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTerms"
              )
            );
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTerms" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "A list of node selector requirements by node's labels.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchExpressions"
                )
              )
            );
          };
          "matchFields" = mkOption {
            description = "A list of node selector requirements by node's fields.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchFields"
                )
              )
            );
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchFields" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchFields" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and adding\n\"weight\" to the sum if the node has pods which matches the corresponding podAffinityTerm; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to a pod label update), the\nsystem may or may not try to eventually evict the pod from its node.\nWhen there are multiple elements, the lists of nodes corresponding to each\npodAffinityTerm are intersected, i.e. all terms must be satisfied.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "podAffinityTerm" = mkOption {
            description = "Required. A pod affinity term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm"
            );
          };
          "weight" = mkOption {
            description = "weight associated with matching the corresponding podAffinityTerm,\nin the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe anti-affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling anti-affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and subtracting\n\"weight\" from the sum if the node has pods which matches the corresponding podAffinityTerm; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the anti-affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the anti-affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to a pod label update), the\nsystem may or may not try to eventually evict the pod from its node.\nWhen there are multiple elements, the lists of nodes corresponding to each\npodAffinityTerm are intersected, i.e. all terms must be satisfied.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "podAffinityTerm" = mkOption {
            description = "Required. A pod affinity term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm"
            );
          };
          "weight" = mkOption {
            description = "weight associated with matching the corresponding podAffinityTerm,\nin the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecSynchronizationPlacementNodePlacementTolerations" = {

      options = {
        "effect" = mkOption {
          description = "Effect indicates the taint effect to match. Empty means match all taint effects.\nWhen specified, allowed values are NoSchedule, PreferNoSchedule and NoExecute.";
          type = (types.nullOr types.str);
        };
        "key" = mkOption {
          description = "Key is the taint key that the toleration applies to. Empty means match all taint keys.\nIf the key is empty, operator must be Exists; this combination means to match all values and all keys.";
          type = (types.nullOr types.str);
        };
        "operator" = mkOption {
          description = "Operator represents a key's relationship to the value.\nValid operators are Exists, Equal, Lt, and Gt. Defaults to Equal.\nExists is equivalent to wildcard for value, so that a pod can\ntolerate all taints of a particular category.\nLt and Gt perform numeric comparisons (requires feature gate TaintTolerationComparisonOperators).";
          type = (types.nullOr types.str);
        };
        "tolerationSeconds" = mkOption {
          description = "TolerationSeconds represents the period of time the toleration (which must be\nof effect NoExecute, otherwise this field is ignored) tolerates the taint. By default,\nit is not set, which means tolerate the taint forever (do not evict). Zero and\nnegative values will be treated as 0 (evict immediately) by the system.";
          type = (types.nullOr types.int);
        };
        "value" = mkOption {
          description = "Value is the taint value the toleration matches to.\nIf the operator is Exists, the value should be empty, otherwise just a regular string.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "effect" = mkOverride 1002 null;
        "key" = mkOverride 1002 null;
        "operator" = mkOverride 1002 null;
        "tolerationSeconds" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadUpdateStrategy" = {

      options = {
        "batchEvictionInterval" = mkOption {
          description = "BatchEvictionInterval Represents the interval to wait before issuing the next\nbatch of shutdowns\n\nDefaults to 1 minute";
          type = (types.nullOr types.str);
        };
        "batchEvictionSize" = mkOption {
          description = "BatchEvictionSize Represents the number of VMIs that can be forced updated per\nthe BatchShutdownInteral interval\n\nDefaults to 10";
          type = (types.nullOr types.int);
        };
        "workloadUpdateMethods" = mkOption {
          description = "WorkloadUpdateMethods defines the methods that can be used to disrupt workloads\nduring automated workload updates.\nWhen multiple methods are present, the least disruptive method takes\nprecedence over more disruptive methods. For example if both LiveMigrate and Shutdown\nmethods are listed, only VMs which are not live migratable will be restarted/shutdown\n\nAn empty list defaults to no automated workload updating";
          type = (types.nullOr (types.listOf types.str));
        };
      };

      config = {
        "batchEvictionInterval" = mkOverride 1002 null;
        "batchEvictionSize" = mkOverride 1002 null;
        "workloadUpdateMethods" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloads" = {

      options = {
        "nodePlacement" = mkOption {
          description = "nodePlacement describes scheduling configuration for specific\nKubeVirt components";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacement"));
        };
        "replicas" = mkOption {
          description = "replicas indicates how many replicas should be created for each KubeVirt infrastructure\ncomponent (like virt-api or virt-controller). Defaults to 2.\nWARNING: this is an advanced feature that prevents auto-scaling for core kubevirt components. Please use with caution!";
          type = (types.nullOr types.int);
        };
      };

      config = {
        "nodePlacement" = mkOverride 1002 null;
        "replicas" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacement" = {

      options = {
        "affinity" = mkOption {
          description = "affinity enables pod affinity/anti-affinity placement expanding the types of constraints\nthat can be expressed with nodeSelector.\naffinity is going to be applied to the relevant kind of pods in parallel with nodeSelector\nSee https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#affinity-and-anti-affinity";
          type = (types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinity"));
        };
        "nodeSelector" = mkOption {
          description = "nodeSelector is the node selector applied to the relevant kind of pods\nIt specifies a map of key-value pairs: for the pod to be eligible to run on a node,\nthe node must have each of the indicated key-value pairs as labels\n(it can have additional labels as well).\nSee https://kubernetes.io/docs/concepts/configuration/assign-pod-node/#nodeselector";
          type = (types.nullOr (types.attrsOf types.str));
        };
        "tolerations" = mkOption {
          description = "tolerations is a list of tolerations applied to the relevant kind of pods\nSee https://kubernetes.io/docs/concepts/configuration/taint-and-toleration/ for more info.\nThese are additional tolerations other than default ones.";
          type = (
            types.nullOr (
              types.listOf (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementTolerations")
            )
          );
        };
      };

      config = {
        "affinity" = mkOverride 1002 null;
        "nodeSelector" = mkOverride 1002 null;
        "tolerations" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinity" = {

      options = {
        "nodeAffinity" = mkOption {
          description = "Describes node affinity scheduling rules for the pod.";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinity")
          );
        };
        "podAffinity" = mkOption {
          description = "Describes pod affinity scheduling rules (e.g. co-locate this pod in the same node, zone, etc. as some other pod(s)).";
          type = (
            types.nullOr (submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinity")
          );
        };
        "podAntiAffinity" = mkOption {
          description = "Describes pod anti-affinity scheduling rules (e.g. avoid putting this pod in the same node, zone, etc. as some other pod(s)).";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinity"
            )
          );
        };
      };

      config = {
        "nodeAffinity" = mkOverride 1002 null;
        "podAffinity" = mkOverride 1002 null;
        "podAntiAffinity" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and adding\n\"weight\" to the sum if the node matches the corresponding matchExpressions; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to an update), the system\nmay or may not try to eventually evict the pod from its node.";
          type = (
            types.nullOr (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecution"
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "preference" = mkOption {
            description = "A node selector term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreference"
            );
          };
          "weight" = mkOption {
            description = "Weight associated with matching the corresponding nodeSelectorTerm, in the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreference" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "A list of node selector requirements by node's labels.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchExpressions"
                )
              )
            );
          };
          "matchFields" = mkOption {
            description = "A list of node selector requirements by node's fields.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchFields"
                )
              )
            );
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchFields" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityPreferredDuringSchedulingIgnoredDuringExecutionPreferenceMatchFields" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "nodeSelectorTerms" = mkOption {
            description = "Required. A list of node selector terms. The terms are ORed.";
            type = (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTerms"
              )
            );
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTerms" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "A list of node selector requirements by node's labels.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchExpressions"
                )
              )
            );
          };
          "matchFields" = mkOption {
            description = "A list of node selector requirements by node's fields.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchFields"
                )
              )
            );
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchFields" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityNodeAffinityRequiredDuringSchedulingIgnoredDuringExecutionNodeSelectorTermsMatchFields" =
      {

        options = {
          "key" = mkOption {
            description = "The label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "Represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists, DoesNotExist. Gt, and Lt.";
            type = types.str;
          };
          "values" = mkOption {
            description = "An array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. If the operator is Gt or Lt, the values\narray must have a single element, which will be interpreted as an integer.\nThis array is replaced during a strategic merge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and adding\n\"weight\" to the sum if the node has pods which matches the corresponding podAffinityTerm; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to a pod label update), the\nsystem may or may not try to eventually evict the pod from its node.\nWhen there are multiple elements, the lists of nodes corresponding to each\npodAffinityTerm are intersected, i.e. all terms must be satisfied.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "podAffinityTerm" = mkOption {
            description = "Required. A pod affinity term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm"
            );
          };
          "weight" = mkOption {
            description = "weight associated with matching the corresponding podAffinityTerm,\nin the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinity" = {

      options = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "The scheduler will prefer to schedule pods to nodes that satisfy\nthe anti-affinity expressions specified by this field, but it may choose\na node that violates one or more of the expressions. The node that is\nmost preferred is the one with the greatest sum of weights, i.e.\nfor each node that meets all of the scheduling requirements (resource\nrequest, requiredDuringScheduling anti-affinity expressions, etc.),\ncompute a sum by iterating through the elements of this field and subtracting\n\"weight\" from the sum if the node has pods which matches the corresponding podAffinityTerm; the\nnode(s) with the highest sum are the most preferred.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOption {
          description = "If the anti-affinity requirements specified by this field are not met at\nscheduling time, the pod will not be scheduled onto the node.\nIf the anti-affinity requirements specified by this field cease to be met\nat some point during pod execution (e.g. due to a pod label update), the\nsystem may or may not try to eventually evict the pod from its node.\nWhen there are multiple elements, the lists of nodes corresponding to each\npodAffinityTerm are intersected, i.e. all terms must be satisfied.";
          type = (
            types.nullOr (
              types.listOf (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecution"
              )
            )
          );
        };
      };

      config = {
        "preferredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
        "requiredDuringSchedulingIgnoredDuringExecution" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "podAffinityTerm" = mkOption {
            description = "Required. A pod affinity term, associated with the corresponding weight.";
            type = (
              submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm"
            );
          };
          "weight" = mkOption {
            description = "weight associated with matching the corresponding podAffinityTerm,\nin the range 1-100.";
            type = types.int;
          };
        };

        config = { };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTerm" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityPreferredDuringSchedulingIgnoredDuringExecutionPodAffinityTermNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecution" =
      {

        options = {
          "labelSelector" = mkOption {
            description = "A label query over a set of resources, in this case pods.\nIf it's null, this PodAffinityTerm matches with no Pods.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector"
              )
            );
          };
          "matchLabelKeys" = mkOption {
            description = "MatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key in (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both matchLabelKeys and labelSelector.\nAlso, matchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "mismatchLabelKeys" = mkOption {
            description = "MismatchLabelKeys is a set of pod label keys to select which pods will\nbe taken into consideration. The keys are used to lookup values from the\nincoming pod labels, those key-value labels are merged with 'labelSelector' as 'key notin (value)'\nto select the group of existing pods which pods will be taken into consideration\nfor the incoming pod's pod (anti) affinity. Keys that don't exist in the incoming\npod labels will be ignored. The default value is empty.\nThe same key is forbidden to exist in both mismatchLabelKeys and labelSelector.\nAlso, mismatchLabelKeys cannot be set when labelSelector isn't set.";
            type = (types.nullOr (types.listOf types.str));
          };
          "namespaceSelector" = mkOption {
            description = "A label query over the set of namespaces that the term applies to.\nThe term is applied to the union of the namespaces selected by this field\nand the ones listed in the namespaces field.\nnull selector and null or empty namespaces list means \"this pod's namespace\".\nAn empty selector ({}) matches all namespaces.";
            type = (
              types.nullOr (
                submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector"
              )
            );
          };
          "namespaces" = mkOption {
            description = "namespaces specifies a static list of namespace names that the term applies to.\nThe term is applied to the union of the namespaces listed in this field\nand the ones selected by namespaceSelector.\nnull or empty namespaces list and null namespaceSelector means \"this pod's namespace\".";
            type = (types.nullOr (types.listOf types.str));
          };
          "topologyKey" = mkOption {
            description = "This pod should be co-located (affinity) or not co-located (anti-affinity) with the pods matching\nthe labelSelector in the specified namespaces, where co-located is defined as running on a node\nwhose value of the label with key topologyKey matches that of any node on which any of the\nselected pods is running.\nEmpty topologyKey is not allowed.";
            type = types.str;
          };
        };

        config = {
          "labelSelector" = mkOverride 1002 null;
          "matchLabelKeys" = mkOverride 1002 null;
          "mismatchLabelKeys" = mkOverride 1002 null;
          "namespaceSelector" = mkOverride 1002 null;
          "namespaces" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionLabelSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelector" =
      {

        options = {
          "matchExpressions" = mkOption {
            description = "matchExpressions is a list of label selector requirements. The requirements are ANDed.";
            type = (
              types.nullOr (
                types.listOf (
                  submoduleOf "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions"
                )
              )
            );
          };
          "matchLabels" = mkOption {
            description = "matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels\nmap is equivalent to an element of matchExpressions, whose key field is \"key\", the\noperator is \"In\", and the values array contains only \"value\". The requirements are ANDed.";
            type = (types.nullOr (types.attrsOf types.str));
          };
        };

        config = {
          "matchExpressions" = mkOverride 1002 null;
          "matchLabels" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementAffinityPodAntiAffinityRequiredDuringSchedulingIgnoredDuringExecutionNamespaceSelectorMatchExpressions" =
      {

        options = {
          "key" = mkOption {
            description = "key is the label key that the selector applies to.";
            type = types.str;
          };
          "operator" = mkOption {
            description = "operator represents a key's relationship to a set of values.\nValid operators are In, NotIn, Exists and DoesNotExist.";
            type = types.str;
          };
          "values" = mkOption {
            description = "values is an array of string values. If the operator is In or NotIn,\nthe values array must be non-empty. If the operator is Exists or DoesNotExist,\nthe values array must be empty. This array is replaced during a strategic\nmerge patch.";
            type = (types.nullOr (types.listOf types.str));
          };
        };

        config = {
          "values" = mkOverride 1002 null;
        };

      };
    "kubevirt.io.v1.KubeVirtSpecWorkloadsNodePlacementTolerations" = {

      options = {
        "effect" = mkOption {
          description = "Effect indicates the taint effect to match. Empty means match all taint effects.\nWhen specified, allowed values are NoSchedule, PreferNoSchedule and NoExecute.";
          type = (types.nullOr types.str);
        };
        "key" = mkOption {
          description = "Key is the taint key that the toleration applies to. Empty means match all taint keys.\nIf the key is empty, operator must be Exists; this combination means to match all values and all keys.";
          type = (types.nullOr types.str);
        };
        "operator" = mkOption {
          description = "Operator represents a key's relationship to the value.\nValid operators are Exists, Equal, Lt, and Gt. Defaults to Equal.\nExists is equivalent to wildcard for value, so that a pod can\ntolerate all taints of a particular category.\nLt and Gt perform numeric comparisons (requires feature gate TaintTolerationComparisonOperators).";
          type = (types.nullOr types.str);
        };
        "tolerationSeconds" = mkOption {
          description = "TolerationSeconds represents the period of time the toleration (which must be\nof effect NoExecute, otherwise this field is ignored) tolerates the taint. By default,\nit is not set, which means tolerate the taint forever (do not evict). Zero and\nnegative values will be treated as 0 (evict immediately) by the system.";
          type = (types.nullOr types.int);
        };
        "value" = mkOption {
          description = "Value is the taint value the toleration matches to.\nIf the operator is Exists, the value should be empty, otherwise just a regular string.";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "effect" = mkOverride 1002 null;
        "key" = mkOverride 1002 null;
        "operator" = mkOverride 1002 null;
        "tolerationSeconds" = mkOverride 1002 null;
        "value" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtStatus" = {

      options = {
        "conditions" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf (submoduleOf "kubevirt.io.v1.KubeVirtStatusConditions")));
        };
        "defaultArchitecture" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "generations" = mkOption {
          description = "";
          type = (
            types.nullOr (
              coerceAttrsOfSubmodulesToListByKey "kubevirt.io.v1.KubeVirtStatusGenerations" "name" [ ]
            )
          );
          apply = attrsToList;
        };
        "observedDeploymentConfig" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "observedDeploymentID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "observedGeneration" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "observedKubeVirtRegistry" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "observedKubeVirtVersion" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "operatorVersion" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "outdatedVirtualMachineInstanceWorkloads" = mkOption {
          description = "";
          type = (types.nullOr types.int);
        };
        "phase" = mkOption {
          description = "KubeVirtPhase is a label for the phase of a KubeVirt deployment at the current time.";
          type = (types.nullOr types.str);
        };
        "synchronizationAddresses" = mkOption {
          description = "";
          type = (types.nullOr (types.listOf types.str));
        };
        "targetDeploymentConfig" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "targetDeploymentID" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "targetKubeVirtRegistry" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "targetKubeVirtVersion" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
      };

      config = {
        "conditions" = mkOverride 1002 null;
        "defaultArchitecture" = mkOverride 1002 null;
        "generations" = mkOverride 1002 null;
        "observedDeploymentConfig" = mkOverride 1002 null;
        "observedDeploymentID" = mkOverride 1002 null;
        "observedGeneration" = mkOverride 1002 null;
        "observedKubeVirtRegistry" = mkOverride 1002 null;
        "observedKubeVirtVersion" = mkOverride 1002 null;
        "operatorVersion" = mkOverride 1002 null;
        "outdatedVirtualMachineInstanceWorkloads" = mkOverride 1002 null;
        "phase" = mkOverride 1002 null;
        "synchronizationAddresses" = mkOverride 1002 null;
        "targetDeploymentConfig" = mkOverride 1002 null;
        "targetDeploymentID" = mkOverride 1002 null;
        "targetKubeVirtRegistry" = mkOverride 1002 null;
        "targetKubeVirtVersion" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtStatusConditions" = {

      options = {
        "lastProbeTime" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "lastTransitionTime" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "message" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "reason" = mkOption {
          description = "";
          type = (types.nullOr types.str);
        };
        "status" = mkOption {
          description = "";
          type = types.str;
        };
        "type" = mkOption {
          description = "";
          type = types.str;
        };
      };

      config = {
        "lastProbeTime" = mkOverride 1002 null;
        "lastTransitionTime" = mkOverride 1002 null;
        "message" = mkOverride 1002 null;
        "reason" = mkOverride 1002 null;
      };

    };
    "kubevirt.io.v1.KubeVirtStatusGenerations" = {

      options = {
        "group" = mkOption {
          description = "group is the group of the thing you're tracking";
          type = types.str;
        };
        "hash" = mkOption {
          description = "hash is an optional field set for resources without generation that are content sensitive like secrets and configmaps";
          type = (types.nullOr types.str);
        };
        "lastGeneration" = mkOption {
          description = "lastGeneration is the last generation of the workload controller involved";
          type = types.int;
        };
        "name" = mkOption {
          description = "name is the name of the thing you're tracking";
          type = types.str;
        };
        "namespace" = mkOption {
          description = "namespace is where the thing you're tracking is";
          type = (types.nullOr types.str);
        };
        "resource" = mkOption {
          description = "resource is the resource type of the thing you're tracking";
          type = types.str;
        };
      };

      config = {
        "hash" = mkOverride 1002 null;
        "namespace" = mkOverride 1002 null;
      };

    };

  };
in
{
  # all resource versions
  options = {
    resources = {
      "kubevirt.io"."v1"."KubeVirt" = mkOption {
        description = "KubeVirt represents the object deploying all KubeVirt resources";
        type = (
          types.attrsOf (
            submoduleForDefinition "kubevirt.io.v1.KubeVirt" "kubevirts" "KubeVirt" "kubevirt.io" "v1"
          )
        );
        default = { };
      };

    }
    // {
      "kubeVirts" = mkOption {
        description = "KubeVirt represents the object deploying all KubeVirt resources";
        type = (
          types.attrsOf (
            submoduleForDefinition "kubevirt.io.v1.KubeVirt" "kubevirts" "KubeVirt" "kubevirt.io" "v1"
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
        name = "kubevirts";
        group = "kubevirt.io";
        version = "v1";
        kind = "KubeVirt";
        attrName = "kubeVirts";
      }
    ];

    resources = {
      "kubevirt.io"."v1"."KubeVirt" = mkAliasDefinitions options.resources."kubeVirts";

    };

    # make all namespaced resources default to the
    # application's namespace
    defaults = [
      {
        group = "kubevirt.io";
        version = "v1";
        kind = "KubeVirt";
        default.metadata.namespace = lib.mkDefault config.namespace;
      }
    ];
  };
}
