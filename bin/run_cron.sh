#!/usr/bin/env bash

compose_api() {
	docker compose -f docker-compose_api.yml -f config/docker-compose_api.override.yml -p ontoportal_docker "$@"
}

ensure_api_dirs() {
	local root="${DATA_DIR:-./data}"
	mkdir -p \
		"$root/api/app" \
		"$root/cron/app" \
		"$root/cron/history" \
		"$root/cron/logs" \
		"$root/shared/repository" \
		"$root/shared/reports" \
		"$root/shared/mgrep" \
		"$root/stores/4store" \
		"$root/stores/solr" \
		"$root/stores/agraph"
}

start() {
	local env_path='.env'
	local bash_cmd=$1

	echo "[+] Running cron script"

	if [ -z "$env_path" ]; then
		echo "[-] Error: Missing required configurations. Please provide the path to your .env file"
		exit 1
	fi

	source "$env_path"
	ensure_api_dirs

	docker_run_cmd=(compose_api run --rm --name cron-service --service-ports ncbo_cron bash -c "$bash_cmd")

	echo "[+] Starting the CRON"
	"${docker_run_cmd[@]}"

	if [ $? -ne 0 ]; then
		echo "[-] Error in run_con function. Exiting..."
		exit 1
	fi

	echo "[+] The CRON is running successfully."
}

start "$1"
