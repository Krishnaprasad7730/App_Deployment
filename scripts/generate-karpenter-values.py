#!/usr/bin/env python3

import json
import sys
from pathlib import Path


def get_output(outputs, name):
    if name not in outputs:
        raise ValueError(f"Missing Terraform output: {name}")

    value = outputs[name].get("value")

    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"Terraform output '{name}' is empty or invalid")

    return value


def yaml_quote(value):
    return json.dumps(value)


def main():
    if len(sys.argv) != 2:
        print(
            "Usage: python3 scripts/generate-karpenter-values.py "
            "<terraform-outputs.json>"
        )
        sys.exit(1)

    input_file = Path(sys.argv[1])

    if not input_file.is_file():
        raise FileNotFoundError(f"Input file not found: {input_file}")

    outputs = json.loads(input_file.read_text())

    cluster = get_output(outputs, "eks_cluster_name")
    project = get_output(outputs, "project_name")
    environment = get_output(outputs, "environment")
    queue = get_output(outputs, "karpenter_interruption_queue_name")
    profile = get_output(outputs, "karpenter_instance_profile_name")

    controller_values = f"""serviceAccount:
  create: true
  name: karpenter

settings:
  clusterName: {yaml_quote(cluster)}
  interruptionQueue: {yaml_quote(queue)}

controller:
  resources:
    requests:
      cpu: "1"
      memory: 1Gi
    limits:
      cpu: "1"
      memory: 1Gi
"""

    config_values = f"""clusterName: {yaml_quote(cluster)}

project: {yaml_quote(project)}
environment: {yaml_quote(environment)}

nodeClass:
  name: employee-portal
  instanceProfile: {yaml_quote(profile)}
  amiAlias: al2023@latest

nodePool:
  name: employee-portal
  nodeClassName: employee-portal

  limits:
    cpu: "20"

  disruption:
    consolidationPolicy: WhenEmptyOrUnderutilized
    consolidateAfter: 1m

  requirements:
    capacityType:
      - on-demand

    instanceTypes:
      - t3.medium
      - t3.large
"""

    Path("argocd/values/karpenter-controller.yaml").write_text(
        controller_values
    )

    Path("charts/karpenter-config/values-dev.yaml").write_text(
        config_values
    )

    print("Karpenter values generated successfully.")
    print(f"Cluster: {cluster}")
    print(f"Environment: {environment}")
    print("Generated controller and NodeClass/NodePool values.")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, FileNotFoundError, json.JSONDecodeError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        sys.exit(1)
