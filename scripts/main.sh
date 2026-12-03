#!/bin/bash

# básicamente para automatizar los tres scripts, los metes los 3 en uno

set -e
./install_lamp.sh
./deploy_wordpress.sh
./setup_letsencrypt_certificate.sh