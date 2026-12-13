# 0003. Java support through nvim-jdtls

- Status: Accepted
- Date: 2026-12-13

## Context
The old setup used nvim-java, an all-in-one plugin. The new config needs per-project JDK selection, jdtls from Mason, Spring Boot, and test and debug added later without redesign.

## Options considered
- nvim-java/nvim-java: downloads and manages its own JDK, jdtls, and test and debug tools; conflicts with the Mason rule and per-project JDK logic; many open issues around tests and DAP.
- mfussenegger/nvim-jdtls: thin, works with native `vim.lsp.config`, per-project logic stays in our Lua.

## Decision
nvim-jdtls plus JavaHello/spring-boot.nvim for Spring Boot. jdtls, and later java-debug-adapter and java-test, come from Mason. Our own `lua/lang/java.lua` computes `java.configuration.runtimes` from the project's Maven Java version or `.sdkmanrc`, with a per-machine override. The server itself runs on JDK 21 or newer.

## Consequences
- More glue code in this repo than with nvim-java, in exchange for control.
- Debug and test later only add jdtls bundles and nvim-dap; no redesign.
- Pin spring-boot.nvim and the Mason versions of java-test when tests are added; both churn.
