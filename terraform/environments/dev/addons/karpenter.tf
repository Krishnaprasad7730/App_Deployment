resource "helm_release" "karpenter_crd" {
  name       = "karpenter-crd"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter-crd"
  version    = "1.15.3"

  namespace = "kube-system"

  wait    = true
  timeout = 600
}

resource "helm_release" "karpenter" {
  name       = "karpenter"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter"
  version    = "1.15.3"

  namespace = "kube-system"

  create_namespace = false

  wait    = true
  timeout = 600

  depends_on = [
    helm_release.karpenter_crd
  ]

  values = [
    yamlencode({
      serviceAccount = {
        create = true
        name   = "karpenter"
      }

      settings = {
        clusterName = data.terraform_remote_state.dev.outputs.eks_cluster_name

        interruptionQueue = data.terraform_remote_state.dev.outputs.karpenter_interruption_queue_name
      }

      controller = {
        resources = {
          requests = {
            cpu    = "1"
            memory = "1Gi"
          }
          limits = {
            cpu    = "1"
            memory = "1Gi"
          }
        }
      }
    })
  ]
}
