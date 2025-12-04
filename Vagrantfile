Vagrant.configure("2") do |config|
  config.vm.synced_folder ".", "/vagrant", disabled: true

  config.vm.define "minikube" do |minikube|

    minikube.vm.provider "docker" do |d|
      d.image = "rastasheep/ubuntu-sshd"
      d.name  = "minikube"
      d.remains_running = true
      d.has_ssh = true
    end

    minikube.vm.hostname = "minikube"

    minikube.ssh.username = "root"
    minikube.ssh.password = "root"
    minikube.ssh.insert_key = false

    minikube.vm.network "private_network", type: "dhcp"
    minikube.vm.boot_timeout = 300

    minikube.vm.provision "shell", path: "install_minikube.sh"
  end
end
