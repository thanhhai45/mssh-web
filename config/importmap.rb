# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
# Chart.js UMD build (copied from node_modules/chart.js/dist/chart.umd.min.js): sets window.Chart.
pin "chart.umd", to: "chart.umd.js"
# three.js (copied from node_modules/three/build, with the module build's "./three.core.min.js"
# import rewritten to the bare "three-core"). Loaded on demand by the home page's Christmas tree.
pin "three", to: "three.module.min.js", preload: false
pin "three-core", to: "three.core.min.js", preload: false
