# Bash Scripts Configuration

This directory contains modular shell configuration files that are sourced by `.zshrc`.

## Files

- **core.sh** - Oh-my-zsh configuration and theme setup
- **environment.sh** - Environment variables (locale, editor, python, conda)
- **aliases.sh** - All command aliases (docker, kubernetes, php, etc.)
- **functions.sh** - Custom shell functions
- **php-setup.sh** - PHP version management and brew links
- **git-helpers.sh** - Git and GitLab helper functions
- **secrets.sh** - Sensitive data like API tokens (⚠️ DO NOT COMMIT!)
- **generate_structure.sh** - Existing project structure generator

### Example secrets.sh
```sh
#!/bin/bash
# Secrets and sensitive data configuration
# WARNING: This file contains sensitive information. Make sure it's in .gitignore!

# GitLab credentials
export GITLAB_TOKEN="<token>"
export GITLAB_URL="https://gitlab.com"
```

## Usage

All files are automatically sourced by `~/.zshrc` in the correct order.

## Security

⚠️ **IMPORTANT**: The `secrets.sh` file contains sensitive information and is included in `.gitignore`. Never commit this file to version control!

## Customization

You can create a `~/.zshrc.local` file for machine-specific overrides that won't be tracked in version control.