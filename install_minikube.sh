#!/bin/bash
set -e

ENABLE_ZSH="${ENABLE_ZSH:-false}"
MINIKUBE_VERSION="v1.35.0"

echo "[INFO] Mise à jour du système"
apt update && apt upgrade -y

echo "[INFO] Installation des dépendances"
apt install -y apt-transport-https ca-certificates curl git conntrack bash-completion iproute2 sudo

############################################
# FIX : création d’un utilisateur vagrant si inexistant
# (les images Docker n'ont pas d’utilisateur vagrant)
############################################

if ! id "vagrant" &>/dev/null; then
    echo "[INFO] Création de l'utilisateur vagrant"
    useradd -m -s /bin/bash vagrant
    echo "vagrant:vagrant" | chpasswd
    usermod -aG sudo vagrant
fi

############################################
# INSTALLATION DE DOCKER (pour Minikube)
############################################

echo "[INFO] Installation de Docker"

apt-get update
apt-get install -y ca-certificates curl gnupg

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  | tee /etc/apt/sources.list.d/docker.list >/dev/null

apt update
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Ajout user vagrant au groupe docker
usermod -aG docker vagrant

############################################
# FIX DOCKER DANS UN CONTENEUR
############################################
echo "[INFO] Fix Docker pour conteneur"

mkdir -p /sys/fs/cgroup/systemd || true

############################################
# INSTALLATION DE MINIKUBE
############################################

echo "[INFO] Installation de Minikube"

curl -Lo minikube "https://storage.googleapis.com/minikube/releases/${MINIKUBE_VERSION}/minikube-linux-amd64"
install minikube /usr/local/bin/
rm -f minikube

############################################
# INSTALLATION kubectl
############################################

echo "[INFO] Installation de kubectl"

curl -LO "https://storage.googleapis.com/kubernetes-release/release/stable.txt"
K8S_VERSION=$(cat stable.txt)

curl -LO "https://storage.googleapis.com/kubernetes-release/release/${K8S_VERSION}/bin/linux/amd64/kubectl"
install kubectl /usr/local/bin/kubectl
rm -f kubectl stable.txt

############################################
# FIX : accès root au Docker socket
############################################

chmod 666 /var/run/docker.sock || true

############################################
# LANCEMENT DE MINIKUBE
############################################

echo "[INFO] Lancement de Minikube avec driver Docker"

# Options nécessaires pour lancer Minikube dans un conteneur :
# - Pas de Systemd
# - Pas de KVM
# - Utilisation explicite du driver Docker
# - CGroup fixes

sudo -u vagrant minikube start --driver=docker --force --embed-certs

############################################
# AUTOCOMPLETION kubectl
############################################

echo "[INFO] Configuration de l'autocomplétion kubectl"

echo 'source <(kubectl completion bash)' >> /home/vagrant/.bashrc
echo 'alias k=kubectl' >> /home/vagrant/.bashrc
echo 'complete -F __start_kubectl k' >> /home/vagrant/.bashrc
chown vagrant:vagrant /home/vagrant/.bashrc

############################################
# ZSH (OPTIONNEL)
############################################

if [[ "$ENABLE_ZSH" == "true" ]]; then
  echo "[INFO] Installation de Zsh et Oh-My-Zsh"

  apt install -y zsh git

  echo "vagrant" | chsh -s /bin/zsh vagrant

  su - vagrant -c 'echo "Y" | sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"'
  su - vagrant -c "git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"

  echo "plugins=(git docker kubectl colored-man-pages aliases copyfile copypath zsh-syntax-highlighting)" >> /home/vagrant/.zshrc
  chown vagrant:vagrant /home/vagrant/.zshrc
fi

############################################
# IP DU CONTAINER
############################################

IP=$(ip -4 addr show | grep -oP '(?<=inet\s)(172\.\d+\.\d+\.\d+)' | head -n1)

echo "[INFO] Minikube fonctionne correctement"
echo "[INFO] Adresse IP du container : $IP"
