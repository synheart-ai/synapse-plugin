# Changelog

All notable changes to this plugin are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.2] - 2026-12-04

### Changed

- **The skill names where Synapse's guidance arrives.** Synapse now returns its
  delivery directive and its notices as the `synapse_directive` and
  `synapse_notice` fields of each result, the part Claude Code reads. The skill
  says to follow the directive silently and to pass a notice on to you once per
  conversation.

## [0.2.1] - 2026-12-03

### Added

- **A warning when Synapse is set up twice (Claude Code).** At the start of each
  session the plugin checks for another MCP server that also points at Synapse:
  any name, in your user config, your config for the project, or the
  repository's `.mcp.json`, by URL or through a bridge such as `mcp-remote`. It
  names each one with the command that removes it, since two servers give
  Claude every Synapse tool twice. It only reads your configuration, prints
  nothing when there is no duplicate, and ignores servers you turned off.

### Changed

- The skill tells the agent to use the plugin's tools when the session warns of
  a duplicate, and to pass the warning on once.
- The README says `synheart synapse setup` (synheart CLI 0.45.0 or later)
  installs the plugin, and not to also add a `synapse` server by hand.
