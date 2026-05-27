# Veturilo SPPA — container workflow
# Usage: make build | make r | make rstudio | make bash | make smoke

IMAGE   := veturilo-sppa:4.5.2
PROJECT := $(CURDIR)
PLATFORM := linux/amd64
RUN := docker run --rm --platform=$(PLATFORM) -v "$(PROJECT)":/project -w /project

.PHONY: build r rstudio bash smoke renv-lock report

build:
	docker build --platform=$(PLATFORM) -t $(IMAGE) .

# Interactive R console inside the container
r:
	$(RUN) -it $(IMAGE) R

# Shell inside the container
bash:
	$(RUN) -it $(IMAGE) bash

# RStudio Server at http://localhost:8787  (user: rstudio  pass: veturilo)
rstudio:
	docker run --rm --platform=$(PLATFORM) -p 8787:8787 \
	  -e PASSWORD=veturilo -e ROOT=true \
	  -v "$(PROJECT)":/home/rstudio/project $(IMAGE)

# Verify the spatial stack loads
smoke:
	$(RUN) $(IMAGE) Rscript -e 'suppressMessages({library(spatstat);library(sf);library(osmdata);library(terra)}); cat("spatstat", as.character(packageVersion("spatstat")), "| sf", as.character(packageVersion("sf")), "| osmdata", as.character(packageVersion("osmdata")), "| GDAL", sf::sf_extSoftVersion()[["GDAL"]], "\n")'

# Regenerate renv.lock as a human-auditable version manifest of the image's
# system library. The Docker image is the reproducibility mechanism; renv.lock
# documents the exact package versions baked into it (no project isolation).
renv-lock:
	$(RUN) $(IMAGE) Rscript -e 'renv::init(bare=TRUE, restart=FALSE); renv::snapshot(library="/usr/local/lib/R/site-library", packages=c("spatstat","sf","terra","sp","osmdata","dplyr","ggplot2"), prompt=FALSE, force=TRUE)'
	rm -rf renv .Rprofile

# Render the R Markdown report to HTML + PDF (report/veturilo_sppa.{html,pdf})
report:
	$(RUN) $(IMAGE) Rscript -e 'rmarkdown::render("report/veturilo_sppa.Rmd", output_format="html_document")'
	$(RUN) $(IMAGE) Rscript -e 'rmarkdown::render("report/veturilo_sppa.Rmd", output_format="pdf_document")'
