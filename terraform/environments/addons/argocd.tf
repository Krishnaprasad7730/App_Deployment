resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = "10.20.4"

  namespace        = "argocd"
  create_namespace = true

  wait    = true
  timeout = 600
}
