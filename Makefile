# Deploy with Kamal. Your machine only needs Docker; settings live in .env.deploy.
.PHONY: deploy-setup deploy sync-releases kamal console logs

deploy-setup:  ## First time: install Docker on the server, start PostgreSQL, deploy the app
	@[ -f .env.deploy ] || (echo "Create .env.deploy from .env.deploy.example first" && exit 1)
	@[ -f config/master.key ] || (echo "config/master.key is missing" && exit 1)
	bin/kamal setup

deploy:        ## Deploy the current working tree
	bin/kamal deploy

sync-releases: ## Copy new releases from GitHub now, without waiting for the daily run
	bin/kamal app exec --reuse --roles web "bin/rails releases:sync"

console:       ## Rails console on the server
	bin/kamal console

logs:          ## Follow the app logs
	bin/kamal logs

kamal:         ## Any Kamal command: make kamal ARGS="app details"
	bin/kamal $(ARGS)
