#!/usr/bin/env bash

kubectl create namespace --save-config api-gateway
kubectl create namespace --save-config authentication
kubectl create namespace --save-config recommendation
kubectl create namespace --save-config benchmark