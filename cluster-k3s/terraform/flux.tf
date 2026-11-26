resource "ssh_resource" "k3s_kubeconfig" {
  depends_on  = [aws_instance.k3s_agent]
  host        = aws_instance.k3s_server.public_ip
  user        = "ubuntu"
  private_key = file(pathexpand(var.ssh_private_key_path))
  timeout     = "5m"

  commands = [
    "until kubectl get nodes | grep -q 'Ready'; do sleep 5; done && sudo cat /etc/rancher/k3s/k3s.yaml"
  ]
}

locals {
  kubeconfig = yamldecode(ssh_resource.k3s_kubeconfig.result)
}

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

  depends_on = [ssh_resource.k3s_kubeconfig]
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
          path     = "./cluster-k3s/apps"
          prune    = true
          wait     = true
        }
      }
    })
  ]

  depends_on = [helm_release.flux2, kubernetes_secret.flux_git_auth]
}
