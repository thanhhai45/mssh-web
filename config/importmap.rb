# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
# Chart.js UMD build (copied from node_modules/chart.js/dist/chart.umd.min.js): sets window.Chart.
# Only the admin pages draw charts, so it is loaded on demand.
pin "chart.umd", to: "chart.umd.js", preload: false
