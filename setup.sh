#!/bin/bash

# Install required apps
clear
echo "Installing dependencies"
sleep 2
sudo apt update
# Create list of apps to install from apps.txt
apps=(`cat apps.txt`)
noofelements=${#apps[*]}
counter=0
list=("")
while [ $counter -lt $noofelements ]
do
    new=("${apps[$counter]}")
    list=("$list ""$new")
    counter=$(( $counter + 1 ))
done
apps=("$list")
sudo apt install $apps -y

# Set Hostname
clear
echo 'Enter a hostname for this server (example ubuntu-server)'
read hostname
sudo hostnamectl hostname $hostname
echo "hostname has been set to $hostname"
sleep 2

# Set up unattended-upgrades (Credit to Jay LaCroix - learnlinux.tv)
clear
echo "Setting up unattended-upgrades...at the prompt please select 'Yes'..."
sleep 2
sudo dpkg-reconfigure --priority=low unattended-upgrades

# Configure OpenSSH-Server (Credit to Jay LaCroix - learnlinux.tv)
clear
echo "Configuring OpenSSH-Server"
echo
echo "Regenerating SSH keys....Please press enter at all prompts..."
sleep 2
sudo ssh-keygen -t ed25519
sudo mv /etc/ssh/sshd_config /etc/ssh/sshd_config.old
sudo cp sshd_config /etc/ssh/sshd_config
echo
echo "SSH configured....restarting service"
sudo systemctl restart ssh
sleep 2

# Choose items
clear
echo "Install Docker & Dockhand?(y/N)"
read docker
clear
echo "Install Ollama AI and OpenWebui in docker?(y/N)"
read ai
clear
echo "Install Nodejs and pm2?(y/N)"
read node

# Remove cloud-init if present and Install common programs
clear
echo "removing cloud-init"
sleep 2
sudo apt purge cloud-init -y

# Update system
clear
echo "Updating the system"
sleep 2
sudo apt dist-upgrade -y

# Install and activate aliases
clear
echo 'Installing and activating aliases'
sleep 2
cat alias.txt >> ~/.bashrc
bash alias.sh &

# Cleaning up unneeded files
clear
echo "Removing unused packages"
sleep 2
sudo apt autoremove -y

# Docker
clear
if [ $docker = "y" ]
then
    clear
    echo "Installing Docker"
    sleep 2
    sudo apt install -y curl wget apt-utils
    echo "Installing Docker"
    curl -fsSL https://get.docker.com -o get-docker.sh
    bash get-docker.sh
    echo "Enabling and starting docker"
    sudo systemctl enable docker
    sudo systemctl start docker
    sudo service docker start
    sudo service docker enable
    sudo usermod -aG docker $USER
    echo "Install Dockhand"
    sudo docker run -d --name dockhand --restart unless-stopped -p 3000:3000 -v /var/run/docker.sock:/var/run/docker.sock -v dockhand_data:/app/data fnsys/dockhand:latest
    sleep 5
    open http://localhost:3000 > /dev/null
fi

# AI in Docker
if [ $ai = "y" ]
then
    clear
    echo "Installing ollama AI with openwebui"
    sleep 2
    curl -fsSL https://ollama.com/install.sh | sh
    sudo sh -c "ollama serve &"
    sleep 5
    ollama pull qwen3.5:2b
    docker run -d -p 8080:8080 --add-host=host.docker.internal:host-gateway -v open-webui:/app/backend/data --name open-webui --restart always ghcr.io/open-webui/open-webui:main
    sudo docker exec -it open-webui ollama pull qwen3.5:2b
    open http://localhost:8080 > /dev/null
    sleep 1
fi

# Nodejs
if [ $node = "y" ]
then
    clear
    echo "First install curl and npm"
    sleep 2
    sudo apt install -y npm curl
    echo "Installing Node Version Manager"
    sleep 2
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
    clear
    echo "Installing node 24"
    sleep 2
    nvm install 24
    clear
    node -v 
    npm -v 
    sleep 2
    echo "PM2 Process manager will now be installed"
    npm install pm2@latest -g
    sleep 2
    cmd=$(pm2 startup | grep sudo)
    echo $cmd | bash
fi

echo "Setup is Complete"
cd ..
rm -rf linux-setup
exec bash
