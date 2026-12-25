#!/bin/sh
set -eu
echo 'Installing Persona 5 Royal "TAKE YOUR TIME" Plymouth boot splash...'
sudo rm -rf /usr/share/plymouth/themes/p5r-take-your-time
sudo cp -a /home/chivda/.local/share/p5r-phantom/plymouth/p5r-take-your-time /usr/share/plymouth/themes/
sudo plymouth-set-default-theme -R p5r-take-your-time
echo 'Done! Reboot to see Persona 5 Royal TAKE YOUR TIME on boot.'
