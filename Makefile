# Deploy with Kamal. Your machine only needs Docker; settings live in .env.deploy.
.PHONY: deploy-setup deploy kamal console logs

deploy-setup:  ## First time: install Docker on the server, start PostgreSQL, deploy the app
	@[ -f .env.deploy ] || (echo "Create .env.deploy from .env.deploy.example first" && exit 1)
	@[ -f config/master.key ] || (echo "config/master.key is missing" && exit 1)
	bin/kamal setup

deploy:        ## Deploy the current working tree
	bin/kamal deploy

console:       ## Rails console on the server
	bin/kamal console

logs:          ## Follow the app logs
	bin/kamal logs

kamal:         ## Any Kamal command: make kamal ARGS="app details"
	bin/kamal $(ARGS)
