resource "helm_release" "flux2" {
  name             = "flux2"
  repository       = "https://fluxcd-community.github.io/helm-charts"
  chart            = "flux2"
  namespace        = "flux-system"
  create_namespace = true

  values = [
    yamlencode({
      imageAutomationController = { create = false }
      imageReflectionController = { create = false }
    })
  ]

  depends_on = [module.eks, aws_eks_pod_identity_association.eso]
}

resource "kubernetes_secret" "flux_git_auth" {
  metadata {
    name      = "flux-system"
    namespace = "flux-system"
  }

  data = {
    username = "git"
    password = data.aws_ssm_parameter.github_token.value
  }

  depends_on = [helm_release.flux2]
}

resource "helm_release" "flux2_sync" {
  name       = "flux2-sync"
  repository = "https://fluxcd-community.github.io/helm-charts"
  chart      = "flux2-sync"
  namespace  = "flux-system"

  values = [
    yamlencode({
      gitRepository = {
        spec = {
          url      = "https://github.com/${var.github_owner}/${var.github_repo}.git"
          interval = "1m"
          ref      = { branch = "main" }
          secretRef = {
            name = kubernetes_secret.flux_git_auth.metadata[0].name
          }
        }
      }
      kustomization = {
        spec = {
          interval = "5m"
          path     = "./clusters-eks/manifests"
          prune    = true
          wait     = true
        }
      }
    })
  ]

  depends_on = [helm_release.flux2, kubernetes_secret.flux_git_auth]
}
