#!/bin/bash

# básicamente para automatizar los tres scripts, los metes los 3 en uno

set -ex
./install_lamp.sh
./setu_letsencrypt_certificate.sh
./deploy_wordpress.sh