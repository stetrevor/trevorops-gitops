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
