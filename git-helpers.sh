#!/bin/bash
# Git and GitLab helper functions

# Function to merge branch to stage
tostage() {
  if [[ $1 == '--help' ]]; then
    echo "\rHow use command"
    echo "\r\nExample:"
    echo "\r\ttostage some-branch \r"
    echo "\rResult:"
    echo "\r\tOn branch some-branch-stage"
    echo "\r\tYour branch from 'origin/stage' and merged some-branch from 'origin/master'(hopelly) "
    echo "\rIf you have conflict in merge branchs, run editor and fix him."
    echo "\r\nYou can use command: \t code . "
    echo "\t\tfor open your Editor ('code' as Visual Studio Code)."
  fi

  if [[ -z $1 ]]; then
    tostage $(git symbolic-ref --short HEAD)
  else 
    echo "Creating new branch '$1-stage' from origin/stage and merge '$1' \r\n"
    git pull --all
    git checkout -B stage origin/stage -- 
    git checkout -B $1-stage
    git merge "$1" --no-edit
    git status
    echo "\r\nCompleted."
  fi 
}

# Function to merge branch to test
totest() {
  if [[ $1 == '--help' ]]; then
    echo "\rHow use command"
    echo "\r\nExample:"
    echo "\r\ttotest some-branch \r"
    echo "\rResult:"
    echo "\r\tOn branch some-branch-test"
    echo "\r\tYour branch from 'origin/test' and merged some-branch from 'origin/master'(hopelly) "
    echo "\rIf you have conflict in merge branchs, run editor and fix him."
    echo "\r\nYou can use command: \t code . "
    echo "\t\tfor open your Editor ('code' as Visual Studio Code)."
  fi

  if [[ -z $1 ]]; then
    totest $(git symbolic-ref --short HEAD)
  else 
    echo "Creating new branch '$1-test' from origin/test and merge '$1' \r\n"
    git pull --all
    git checkout -B test origin/test -- 
    git checkout -B $1-test
    git merge "$1" --no-edit
    git status
    echo "\r\nCompleted."
  fi 
}

_create_gitlab_mr() {
    local source_branch="$1"
    local target_branch="$2"
    local title="$3"
    local labels="${4:-}"  # Optional labels parameter
    local description="${5:-}"  # Optional description parameter
    local project_id=$(_get_project_id)
    
    if [[ -z "$GITLAB_TOKEN" || -z "$project_id" ]]; then
        echo "Error: GITLAB_TOKEN and project_id must be set"
        return 1
    fi
    
    # Build JSON data with proper escaping
    local mr_data=$(cat <<EOF
{
    "source_branch": "$source_branch",
    "target_branch": "$target_branch",
    "title": "$title",
    "remove_source_branch": true$(
        [[ -n "$labels" ]] && echo ",\"labels\": \"$labels\""
    )$(
        [[ -n "$description" ]] && echo ",\"description\": \"$description\""
    )
}
EOF
)
    
    local response=$(curl -s -X POST \
        -H "PRIVATE-TOKEN: $GITLAB_TOKEN" \
        -H "Content-Type: application/json" \
        -d "$mr_data" \
        "$GITLAB_URL/api/v4/projects/$project_id/merge_requests")
    
    local mr_url=$(echo "$response" | grep -o '"web_url":"[^"]*"' | cut -d'"' -f4)
    
    if [[ -n "$mr_url" ]]; then
        echo "✅ Merge request created: $mr_url"
    else
        echo "❌ Failed to create merge request"
        echo "Response: $response"
        return 1
    fi
}

# Enhanced function that returns the full response for MR ID extraction
_create_gitlab_mr_with_response() {
    local source_branch="$1"
    local target_branch="$2"
    local title="$3"
    local labels="${4:-}"  # Optional labels parameter
    local description="${5:-}"  # Optional description parameter
    local project_id=$(_get_project_id)
    
    if [[ -z "$GITLAB_TOKEN" || -z "$project_id" ]]; then
        echo "Error: GITLAB_TOKEN and project_id must be set" >&2
        return 1
    fi
    
    # Build JSON data with proper escaping and format description
    local formatted_description=""
    if [[ -n "$description" ]]; then
        # Escape quotes and convert newlines to \n for JSON
        formatted_description=$(echo "$description" | sed 's/"/\\"/g' | sed 's/$//' | tr '\n' ' ' | sed 's/  */ /g' | sed 's/^ *//' | sed 's/ *$//')
    fi
    
    # Escape quotes in title for JSON
    local escaped_title=$(echo "$title" | sed 's/"/\\"/g')
    
    # Build JSON data properly
    local mr_data='{"source_branch": "'$source_branch'", "target_branch": "'$target_branch'", "title": "'$escaped_title'", "remove_source_branch": true'
    
    if [[ -n "$labels" ]]; then
        mr_data="${mr_data}, \"labels\": \"$labels\""
    fi
    
    if [[ -n "$formatted_description" ]]; then
        mr_data="${mr_data}, \"description\": \"$formatted_description\""
    fi
    
    mr_data="${mr_data}}"
    
    # Debug output
    echo "🔍 DEBUG: Creating MR with the following data:" >&2
    echo "Project ID: $project_id" >&2
    echo "URL: $GITLAB_URL/api/v4/projects/$project_id/merge_requests" >&2
    echo "JSON Data: $mr_data" >&2
    echo "Token length: ${#GITLAB_TOKEN} chars" >&2
    echo "" >&2

    local response=$(curl -s -X POST \
        -H "PRIVATE-TOKEN: $GITLAB_TOKEN" \
        -H "Content-Type: application/json" \
        -d "$mr_data" \
        "$GITLAB_URL/api/v4/projects/$project_id/merge_requests")
    
    echo "🔍 DEBUG: API Response:" >&2
    echo "$response" >&2
    echo "" >&2
    
    local mr_url=$(echo "$response" | grep -o '"web_url":"[^"]*"' | cut -d'"' -f4)
    
    if [[ -n "$mr_url" ]]; then
        echo "✅ Merge request created" >&2
        # Return only the JSON response for parsing
        echo "$response"
    else
        echo "❌ Failed to create merge request" >&2
        echo "Response: $response" >&2
        return 1
    fi
}

_safe_push() {
    local branch="$1"
    local remote="${2:-origin}"
    local max_attempts=3
    local attempt=1
    
    while [[ $attempt -le $max_attempts ]]; do
        echo "⬆️ Pushing $branch (attempt $attempt/$max_attempts)..."
        
        # Try different push strategies
        if [[ $attempt -eq 1 ]]; then
            # Normal push
            git push "$remote" "$branch"
        elif [[ $attempt -eq 2 ]]; then
            # Push with upstream
            git push -u "$remote" "$branch"
        else
            # Force push with lease (safer than force)
            git push --force-with-lease "$remote" "$branch"
        fi

        if [[ $? -eq 0 ]]; then
            echo "✅ Successfully pushed $branch"
            return 0
        fi
        
        echo "❌ Push attempt $attempt failed"
        
        if [[ $attempt -lt $max_attempts ]]; then
            echo "⏳ Waiting 2 seconds before retry..."
            sleep 2
            
            # Try to fix common issues
            echo "🔄 Fetching latest changes..."
            git fetch "$remote"
            
            # Check if branch exists remotely and needs merge
            if git show-ref --verify --quiet "refs/remotes/$remote/$branch"; then
                echo "📋 Remote branch exists, trying to pull..."
                git pull "$remote" "$branch" --no-edit
            fi
        fi
        
        ((attempt++))
    done
    
    echo "❌ Failed to push $branch after $max_attempts attempts"
    return 1
}




tomr() {
  if [[ $1 == '--help' ]]; then
    echo "Usage: tomr [branch-name]"
    echo ""
    echo "Creates merge requests for both master and test branches"
    echo "If no branch name provided, uses current branch"
    echo ""
    echo "What it does:"
    echo "  1. Creates branch-name-test from origin/test"
    echo "  2. Merges branch-name into branch-name-test"
    echo "  3. Pushes both branches"
    echo "  4. Creates MR: branch-name -> origin/master"
    echo "  5. Creates MR: branch-name-test -> origin/test"
    echo ""
    echo "Configuration required:"
    echo "  - Set GITLAB_TOKEN (personal access token)"
    echo "  - Set project_id (GitLab project ID)"
    return 0
  fi

  # Validate environment
  if [[ -z "$GITLAB_TOKEN" ]]; then
    echo "❌ Error: GITLAB_TOKEN not set. Please export GITLAB_TOKEN=your-token" >&2
    return 1
  fi

  if [[ -z "$GITLAB_URL" ]]; then
    echo "❌ Error: GITLAB_URL not set. Please export GITLAB_URL=https://gitlab.example.com" >&2
    return 1
  fi

  # Get current branch
  local sourceBranch="${1:-$(git symbolic-ref --short HEAD 2>/dev/null)}"
  if [[ -z "$sourceBranch" ]]; then
    echo "❌ Error: Could not determine current branch" >&2
    return 1
  fi

  # Ensure we're in a git repository
  if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "❌ Error: Not in a git repository" >&2
    return 1
  fi

  local testBranch="${sourceBranch}-test"

  echo "🚀 Starting MR creation process for branch: $sourceBranch"
  echo "📍 Project: $(basename $(git rev-parse --show-toplevel))"
  echo ""
  
  echo "📋 Switching to source branch: $sourceBranch"
  git checkout "$sourceBranch"
  if [[ $? -ne 0 ]]; then
    echo "❌ Failed to checkout source branch: $sourceBranch"
    return 1
  fi
  
  echo "⬇️ Pulling latest changes..."
  git pull --all
  
  echo "🌿 Creating test branch: $testBranch from origin/test"
  git checkout -B test origin/test --
  git checkout -B "$testBranch"
  
  echo "🔀 Merging $sourceBranch into $testBranch"
  git merge "$sourceBranch" --no-edit
  if [[ $? -ne 0 ]]; then
    echo "❌ Merge conflict detected. Please resolve conflicts and run 'git push' manually"
    echo "Then create MRs manually or re-run tomr"
    return 1
  fi
  
  echo "⬆️ Pushing test branch: $testBranch"
  # First try normal push using HEAD:branch syntax
  if ! git push origin "HEAD:$testBranch" 2>/dev/null; then
    echo "⚠️  Remote branch exists with different history. Force pushing..."
    git push --force-with-lease origin "HEAD:$testBranch"
    if [[ $? -ne 0 ]]; then
      echo "❌ Failed to push test branch even with force"
      return 1
    fi
  fi
  
  echo "⬆️ Pushing source branch: $sourceBranch"
  git checkout "$sourceBranch"
  # First try normal push using HEAD:branch syntax
  if ! git push origin "HEAD:$sourceBranch" 2>/dev/null; then
    echo "⚠️  Remote source branch exists with different history. Force pushing..."
    git push --force-with-lease origin "HEAD:$sourceBranch"
    if [[ $? -ne 0 ]]; then
      echo "❌ Failed to push source branch even with force"
      return 1
    fi
  fi
  
  echo ""
  echo "📝 Creating merge requests..."
  
  # Create MR to master
  echo "Step 1: Creating MR to master"
  tomr_master "$sourceBranch"
  
  # Create MR to test
  echo "Step 2: Creating MR to test"
  tomr_test "$testBranch"
  
  echo ""
  echo "✅ Process completed!"
  echo "Current branch: $(git symbolic-ref --short HEAD)"
}



# List all open MRs for current project
list_mrs() {
  local project_id=$(_get_project_id)
  if [[ $? -ne 0 ]]; then
    return 1
  fi

  echo "📋 Open Merge Requests:"
  curl -s -H "PRIVATE-TOKEN: $GITLAB_TOKEN" \
    "$GITLAB_URL/api/v4/projects/$project_id/merge_requests?state=opened" | \
    jq -r '.[] | "• \(.title) (\(.source_branch) → \(.target_branch))\n  \(.web_url)"'
}

# Create MR with custom options
create_mr() {
  local branch="${1:-$(git symbolic-ref --short HEAD)}"
  local target="${2:-master}"
  local title="${3:-[$branch] Feature implementation}"
  local labels="${4:-}"
  local description="${5:-}"
  
  echo "🚀 Creating MR: $branch -> $target"
  
  # Ensure branch is pushed
  git push origin "HEAD:$branch" || {
    echo "❌ Failed to push branch"
    return 1
  }
  
  _create_gitlab_mr "$branch" "$target" "$title" "$labels" "$description"
}

# Get latest commit message with ticket pattern
_get_ticket_from_commits() {
  local branch="${1:-HEAD}"
  # Look for pattern like AQD-123, SHOP-4321 etc in recent commits
  local ticket=$(git log "$branch" -10 --pretty=format:"%s" | grep -o -E '[A-Z]{2,5}-[0-9]{1,9}' | head -1)
  echo "$ticket"
}

# Get MR title from latest commit or branch name
_get_mr_title() {
  local branch="${1:-$(git symbolic-ref --short HEAD)}"
  local default_title="[$branch] Feature implementation"
  
  # Try to get ticket from commits
  local ticket=$(_get_ticket_from_commits "$branch")
  
  if [[ -n "$ticket" ]]; then
    # Get the full commit message with this ticket
    local commit_msg=$(git log "$branch" -10 --pretty=format:"%s" | grep "$ticket" | head -1)
    if [[ -n "$commit_msg" ]]; then
      echo "$commit_msg"
    else
      echo "$ticket: Feature implementation"
    fi
  else
    echo "$default_title"
  fi
}

# Quick MR to master
tomr_master() {
  local branch="${1:-$(git symbolic-ref --short HEAD)}"
  
  echo "🚀 Pushing $branch and creating MR..."
  
  # Ensure branch exists locally and is up to date
  git checkout "$branch" 2>/dev/null || {
    echo "❌ Error: Branch '$branch' does not exist locally"
    return 1
  }
  
  # Get title from commits
  local title=$(_get_mr_title "$branch")
  echo "📝 MR Title: $title"
  
  # Try with increased timeout and compression, using HEAD:branch syntax
  git -c http.postBuffer=524288000 push origin "HEAD:$branch"
  
  if [[ $? -eq 0 ]]; then
    local labels=$(_get_labels_for_environment "master")
    _create_gitlab_mr "$branch" "master" "$title" "$labels" "- - -"
  else
    echo "❌ Push failed. Trying alternative method..."
    # Try setting upstream and pushing
    git push -u origin "HEAD:$branch"
    if [[ $? -eq 0 ]]; then
      local labels=$(_get_labels_for_environment "master")
      _create_gitlab_mr "$branch" "master" "$title" "$labels" "- - -"
    else
      echo "❌ Push failed. Trying with safe_push..."
      # Use the safe_push function which has more retry logic
      _safe_push "$branch"
      if [[ $? -eq 0 ]]; then
        _create_gitlab_mr "$branch" "master" "$title" "environment::prod,type::analytics" "- - -"
      fi
    fi
  fi
}

# Quick MR to test (assumes branch already exists and is pushed)
tomr_test() {
  local branch="${1:-$(git symbolic-ref --short HEAD)}"
  local title=$(_get_mr_title "$branch")
  
  echo "🚀 Creating MR: $branch -> test"
  echo "📝 MR Title: $title"
  
  # Just create the MR, assuming branch is already pushed
  _create_gitlab_mr "$branch" "test" "$title" "environment::test,type::analytics" "- -"
}

_get_labels_for_environment() {
  local environment="$1"
  local remote_url=$(git remote get-url origin 2>/dev/null)
  
  # Check if this is atd/shop, smt/front, or smt/aws repository
  if [[ "$remote_url" == *"/atd/shop"* || "$remote_url" == *"/smt/front"* || "$remote_url" == *"/smt/aws"* ]]; then
    case "$environment" in
      master|main|prod)
        echo "enviroment::prod,type::analytics"
        ;;
      test)
        echo "enviroment::test,type::analytics"
        ;;
      stage)
        echo "enviroment::stage,type::analytics"
        ;;
      dev)
        echo "enviroment::dev,type::analytics"
        ;;
      *)
        echo "type::analytics"
        ;;
    esac
  else
    # Default labels for other repositories
    case "$environment" in
      master|main|prod)
        echo "environment::prod,type::analytics"
        ;;
      test)
        echo "environment::test,type::analytics"
        ;;
      stage)
        echo "environment::stage,type::analytics"
        ;;
      dev)
        echo "environment::dev,type::analytics"
        ;;
      *)
        echo "type::analytics"
        ;;
    esac
  fi
}

_get_project_id() {
  if [[ -z "$GITLAB_TOKEN" ]]; then
    echo "Error: GITLAB_TOKEN must be set" >&2
    return 1
  fi

  if [[ -z "$GITLAB_URL" ]]; then
    echo "Error: GITLAB_URL must be set" >&2
    return 1
  fi

  local remote_url=$(git remote get-url origin 2>/dev/null)
  if [[ -z "$remote_url" ]]; then
    echo "Error: Could not get remote URL" >&2
    return 1
  fi

  local project_path=$(echo "$remote_url" | sed 's/.*[:/]\([^/]*\/[^/]*\)\.git/\1/')
  local encoded_path=$(echo "$project_path" | sed 's/\//%2F/g')

  local project_info=$(curl -s -H "PRIVATE-TOKEN: $GITLAB_TOKEN" \
    "$GITLAB_URL/api/v4/projects/$encoded_path")

  local project_id=$(echo "$project_info" | grep -o '"id":[0-9]*' | head -1 | cut -d':' -f2)

  if [[ -n "$project_id" && "$project_id" =~ ^[0-9]+$ ]]; then
    echo "$project_id"
  else
    echo "Error: Failed to get project ID for $project_path" >&2
    echo "Debug: $project_info" >&2
    return 1
  fi
}

# Main gito command dispatcher
gito() {
  local cmd="$1"
  shift
  
  case "$cmd" in
    branch)
      _gito_branch "$@"
      ;;
    mr)
      _gito_mr "$@"
      ;;
    mrc)
      _gito_mrc "$@"
      ;;
    back)
      _gito_back "$@"
      ;;
    silent-merge)
      shift
      _gito_silent_merge "$@"
      ;;
    --help|help)
      _gito_help
      ;;
    *)
      echo "❌ Unknown command: $cmd"
      echo "Use 'gito help' for available commands"
      return 1
      ;;
  esac
}

# Help function
_gito_help() {
  echo "🚀 Gito - Enhanced Git Operations"
  echo ""
  echo "Commands:"
  echo "  gito branch <suffix>     Create branch with suffix from current branch"
  echo "  gito mr [targets]        Create merge requests from current branch to targets"
  echo "  gito mrc <mr_id> [...]   Close merge request(s) by ID"
  echo "  gito back                Switch back to base branch (removes suffix)"
  echo ""
  echo "What each command does:"
  echo "  • gito branch: Creates NEW branch with suffix (switches to it)"
  echo "  • gito mr: Creates MRs from CURRENT branch (no new branches created)"
  echo "  • gito mrc: Closes merge request(s) by ID (supports multiple IDs)"
  echo "  • gito back: Switches to base branch (feature-123-test → feature-123)"
  echo ""
  echo "Examples:"
  echo "  gito branch test         # Creates feature-123-test from feature-123"
  echo "  gito branch stage        # Creates feature-123-stage from feature-123"
  echo "  gito mr                  # Creates MRs to master,test (default)"
  echo "  gito mr master,stage,test # Creates dependency chain: dev→test→stage→master"
  echo "  gito mrc 410             # Closes merge request !410"
  echo "  gito mrc 410 411 412     # Closes multiple merge requests"
  echo "  gito back                # From feature-123-test → feature-123"
  echo ""
  echo "Dependency Chain Workflow:"
  echo "  gito mr dev,test,stage,master creates:"
  echo "  1. feature-123-dev → dev"
  echo "  2. feature-123-test → test (depends on dev MR)"
  echo "  3. feature-123-stage → stage (depends on test & dev MRs)"
  echo "  4. feature-123 → master (depends on stage, test & dev MRs)"
  echo ""
  echo "MR Dependency Descriptions:"
  echo "  Each MR automatically includes dependency information in its description:"
  echo "  • gito mr test,master → master MR gets: '* Depends on !XXX (MR to test)'"
  echo "  • gito mr test,stage,master → stage: '* Depends on !XXX (MR to test)'"
  echo "                             → master: '* Depends on !XXX (MR to stage)'"
  echo "                                      '* Depends on !XXX (MR to test)'"
  echo ""
  echo "Branch Creation Logic:"
  echo "  • dev/test/stage: Auto-creates suffixed branches"
  echo "  • master/main: Uses current branch directly"
  echo ""
  echo "Requirements:"
  echo "  - GITLAB_TOKEN must be set"
  echo "  - GITLAB_URL must be set"
}

# Create branch with suffix
_gito_branch() {
  local suffix="$1"
  
  if [[ -z "$suffix" ]]; then
    echo "❌ Error: Suffix is required"
    echo "Usage: gito branch <suffix>"
    return 1
  fi
  
  local current_branch=$(git symbolic-ref --short HEAD 2>/dev/null)
  if [[ -z "$current_branch" ]]; then
    echo "❌ Error: Could not determine current branch"
    return 1
  fi
  
  local new_branch="${current_branch}-${suffix}"
  
  echo "🌿 Creating branch: $new_branch"
  echo "📍 From: $current_branch"
  
  # Check if target branch already exists
  if git show-ref --verify --quiet "refs/heads/$new_branch"; then
    echo "⚠️  Branch $new_branch already exists locally"
    echo "🔄 Switching to existing branch"
    git checkout "$new_branch"
    return 0
  fi
  
  # Create new branch from current branch
  git checkout -b "$new_branch"
  if [[ $? -eq 0 ]]; then
    echo "✅ Successfully created and switched to: $new_branch"
  else
    echo "❌ Failed to create branch: $new_branch"
    return 1
  fi
}

# Create merge requests to specified branches with dependency chain
_gito_mr() {
  local targets="$1"
  
  # Default targets if none specified
  if [[ -z "$targets" ]]; then
    targets="master,test"
  fi
  
  # Validate environment
  if [[ -z "$GITLAB_TOKEN" ]]; then
    echo "❌ Error: GITLAB_TOKEN not set. Please export GITLAB_TOKEN=your-token" >&2
    return 1
  fi

  if [[ -z "$GITLAB_URL" ]]; then
    echo "❌ Error: GITLAB_URL not set. Please export GITLAB_URL=https://gitlab.example.com" >&2
    return 1
  fi
  
  local current_branch=$(git symbolic-ref --short HEAD 2>/dev/null)
  if [[ -z "$current_branch" ]]; then
    echo "❌ Error: Could not determine current branch"
    return 1
  fi
  
  echo "🚀 Creating MRs with dependency chain workflow"
  echo "🎯 Target branches: $targets"
  echo "📍 Base branch: $current_branch"
  echo ""
  
  # Parse targets and sort them in dependency order
  local sorted_targets=()
  local has_dev=false
  local has_test=false
  local has_stage=false
  local has_master=false
  local has_main=false
  
  # Check which targets are requested
  for target in $(echo "$targets" | tr ',' ' '); do
    target=$(echo "$target" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    case "$target" in
      dev) has_dev=true ;;
      test) has_test=true ;;
      stage) has_stage=true ;;
      master) has_master=true ;;
      main) has_main=true ;;
    esac
  done
  
  # Build dependency chain: dev → test → stage → master/main
  if [[ "$has_dev" == true ]]; then
    sorted_targets+=("dev")
  fi
  if [[ "$has_test" == true ]]; then
    sorted_targets+=("test")
  fi
  if [[ "$has_stage" == true ]]; then
    sorted_targets+=("stage")
  fi
  if [[ "$has_master" == true ]]; then
    sorted_targets+=("master")
  fi
  if [[ "$has_main" == true ]]; then
    sorted_targets+=("main")
  fi
  
  # Track MR IDs for dependency descriptions and URLs for final display
  # Using simple string-based storage for Bash 3.2 compatibility
  mr_ids_storage=""
  
  # Helper function to get MR ID
  get_mr_id() {
    local key="$1"
    # Look for key:value pattern in storage using sed
    local value=$(echo "$mr_ids_storage" | sed -n "s/.* $key:\([0-9]*\).*/\1/p")
    if [[ -n "$value" ]]; then
      echo "$value"
      return 0
    fi
    echo ""
  }
  
  # Helper function to set MR ID
  set_mr_id() {
    local key="$1"
    local value="$2"
    # Add key:value pair to storage (space-separated)
    mr_ids_storage="$mr_ids_storage $key:$value"
  }
  local mr_urls_list=""
  local success_count=0
  local total_count=${#sorted_targets[@]}
  
  # Get MR title from commits
  local title=$(_get_mr_title "$current_branch")
  echo "📝 MR Title: $title"
  echo ""
  
  # Process each target in dependency order
  for target in "${sorted_targets[@]}"; do
    local source_branch="$current_branch"
    local target_branch="$target"
    
    # For dev/test/stage, create suffixed branches first (unless already on one)
    if [[ "$target" == "dev" || "$target" == "test" || "$target" == "stage" ]]; then
      local suffixed_branch="${current_branch}-${target}"
      
      # Check if current branch already has the target suffix
      if [[ "$current_branch" == *-${target} ]]; then
        echo "📍 Already on ${target} branch: $current_branch"
        echo "⬆️ Pushing current branch..."
        if ! git push origin "HEAD:$current_branch" 2>/dev/null; then
          echo "⚠️  Push failed, trying with force-with-lease..."
          if ! git push --force-with-lease origin "HEAD:$current_branch"; then
            echo "❌ Failed to push branch: $current_branch"
            continue
          fi
        fi
        source_branch="$current_branch"
      else
        # Check if current branch already has a different suffix
        if [[ "$current_branch" == *-dev || "$current_branch" == *-test || "$current_branch" == *-stage ]]; then
          echo "⚠️  WARNING: Current branch '$current_branch' already has a suffix!"
          echo "❌ Cannot create '$suffixed_branch' - this would create duplicate suffixes"
          echo "💡 Solutions:"
          echo "   1. Use 'gito back' to return to base branch first"
          echo "   2. Switch to the appropriate branch manually"
          echo "   3. Create MR from current branch to different target"
          echo ""
          echo "🛑 Skipping $target to prevent mistakes"
          continue
        fi
        
        echo "🌿 Creating branch: $suffixed_branch"
        
        # Check if branch already exists
        if git show-ref --verify --quiet "refs/heads/$suffixed_branch"; then
          echo "⚠️  Branch $suffixed_branch already exists, using existing branch"
          git checkout "$suffixed_branch"
        else
          # Create new branch from current branch
          git checkout "$current_branch"
          git checkout -b "$suffixed_branch"
          if [[ $? -ne 0 ]]; then
            echo "❌ Failed to create branch: $suffixed_branch"
            continue
          fi
        fi
        
        # Push the suffixed branch
        echo "⬆️ Pushing $suffixed_branch..."
        if ! git push origin "HEAD:$suffixed_branch" 2>/dev/null; then
          echo "⚠️  Push failed, trying with force-with-lease..."
          if ! git push --force-with-lease origin "HEAD:$suffixed_branch"; then
            echo "❌ Failed to push branch: $suffixed_branch"
            continue
          fi
        fi
        
        source_branch="$suffixed_branch"
      fi
    else
      # For master/main, use current branch and ensure it's pushed
      echo "⬆️ Pushing current branch for $target..."
      if ! git push origin "HEAD:$current_branch" 2>/dev/null; then
        echo "⚠️  Push failed, trying with force-with-lease..."
        if ! git push --force-with-lease origin "HEAD:$current_branch"; then
          echo "❌ Failed to push branch"
          continue
        fi
      fi
    fi
    
    # Build dependency description
    local description="–"
    local deps=()
    
    # Add dependencies based on chain - each target depends on all previous targets in the chain
    # Get MR IDs right before we need them (after previous MRs have been created)
    local dev_mr_id=$(get_mr_id "dev")
    local test_mr_id=$(get_mr_id "test")
    local stage_mr_id=$(get_mr_id "stage")
    
    
    if [[ "$target" == "test" && -n "$dev_mr_id" ]]; then
      deps+=("!${dev_mr_id} (MR to dev)")
    fi
    if [[ "$target" == "stage" ]]; then
      if [[ -n "$test_mr_id" ]]; then
        deps+=("!${test_mr_id} (MR to test)")
      fi
      if [[ -n "$dev_mr_id" ]]; then
        deps+=("!${dev_mr_id} (MR to dev)")
      fi
    fi
    if [[ "$target" == "master" || "$target" == "main" ]]; then
      if [[ -n "$stage_mr_id" ]]; then
        deps+=("!${stage_mr_id} (MR to stage)")
      fi
      if [[ -n "$test_mr_id" ]]; then
        deps+=("!${test_mr_id} (MR to test)")
      fi
      if [[ -n "$dev_mr_id" ]]; then
        deps+=("!${dev_mr_id} (MR to dev)")
      fi
    fi
    
    # Format dependencies
    if [[ ${#deps[@]} -gt 0 ]]; then
      description=""
      for dep in "${deps[@]}"; do
        description="${description}* Depends on ${dep}\n"
      done
    fi
    
    echo "📋 Creating MR: $source_branch → $target_branch"
    
    # Set appropriate labels based on target
    local labels=$(_get_labels_for_environment "$target_branch")
    
    # Create MR and capture ID and URL
    local mr_response=$(_create_gitlab_mr_with_response "$source_branch" "$target_branch" "Draft: $title" "$labels" "$description")
    local mr_id=$(echo "$mr_response" | grep -o '"iid":[0-9]*' | cut -d':' -f2)
    # Extract URL from the JSON response - look for the merge request specific web_url
    local mr_url=$(echo "$mr_response" | grep -o '"web_url":"[^"]*merge_requests[^"]*"' | cut -d'"' -f4)
    
    if [[ -n "$mr_id" ]]; then
      set_mr_id "$target_branch" "$mr_id"
      if [[ -n "$mr_url" ]]; then
        # Store URL for final display
        local env_name="$target_branch"
        case "$target_branch" in
          master|main) env_name="prod" ;;
          dev) env_name="dev" ;;
          test) env_name="test" ;;
          stage) env_name="stage" ;;
        esac
        mr_urls_list="${mr_urls_list}MR to $env_name $mr_url\n"
      fi
      ((success_count++))
      echo "✅ Created MR !$mr_id"
    else
      echo "❌ Failed to create MR"
    fi
    echo ""
  done
  
  echo "📊 Results: $success_count/$total_count MRs created successfully"
  echo ""
  
  # Display all created MRs with URLs
  if [[ $success_count -gt 0 && -n "$mr_urls_list" ]]; then
    echo "🔗 Created Merge Requests:"
    echo -e "$mr_urls_list"
  fi
  
  # Return to base branch after MR creation
  echo ""
  echo "🔄 Returning to base branch..."
  if _return_to_base_branch true; then
    echo "✅ Returned to base branch"
  else
    echo "⚠️  Could not return to base branch automatically"
  fi
  
  if [[ $success_count -eq $total_count ]]; then
    echo ""
    echo "✅ All merge requests created successfully!"
    return 0
  else
    echo ""
    echo "⚠️  Some merge requests failed"
    return 1
  fi
}

# Close merge request by ID
_gito_mrc() {
  if [[ $# -eq 0 ]]; then
    echo "❌ Error: At least one MR ID is required"
    echo "Usage: gito mrc <mr_id> [mr_id2] [mr_id3] ..."
    echo "Examples:"
    echo "  gito mrc 410              # Close single MR"
    echo "  gito mrc 410 411 412      # Close multiple MRs"
    return 1
  fi
  
  # Validate all MR IDs are numeric
  for mr_id in "$@"; do
    if ! [[ "$mr_id" =~ ^[0-9]+$ ]]; then
      echo "❌ Error: MR ID must be a number: $mr_id"
      echo "Usage: gito mrc <mr_id> [mr_id2] [mr_id3] ..."
      return 1
    fi
  done
  
  # Validate environment
  if [[ -z "$GITLAB_TOKEN" ]]; then
    echo "❌ Error: GITLAB_TOKEN not set. Please export GITLAB_TOKEN=your-token" >&2
    return 1
  fi

  if [[ -z "$GITLAB_URL" ]]; then
    echo "❌ Error: GITLAB_URL not set. Please export GITLAB_URL=https://gitlab.example.com" >&2
    return 1
  fi
  
  local project_id=$(_get_project_id)
  if [[ -z "$project_id" ]]; then
    echo "❌ Error: Could not determine project ID"
    return 1
  fi
  
  # Helper function to close a single MR
  close_single_mr() {
    local mr_id="$1"
    
    # Get the current state before attempting to close
    local current_response=$(curl -s -H "PRIVATE-TOKEN: $GITLAB_TOKEN" \
      "$GITLAB_URL/api/v4/projects/$project_id/merge_requests/$mr_id")
    
    local current_state=$(echo "$current_response" | grep -o '"state":"[^"]*"' | cut -d'"' -f4)
    local mr_url=$(echo "$current_response" | grep -o '"web_url":"[^"]*merge_requests[^"]*"' | cut -d'"' -f4)
    
    # Check if MR is already closed or merged
    if [[ "$current_state" == "closed" ]]; then
      echo "ℹ️  Merge request !$mr_id is already closed"
      if [[ -n "$mr_url" ]]; then
        echo "🔗 $mr_url"
      fi
      return 0
    elif [[ "$current_state" == "merged" ]]; then
      echo "ℹ️  Merge request !$mr_id is already merged and cannot be closed"
      if [[ -n "$mr_url" ]]; then
        echo "🔗 $mr_url"
      fi
      return 0
    fi
    
    echo "🔒 Closing merge request !$mr_id..."
    
    # Close the merge request using GitLab API
    local response=$(curl -s -X PUT \
      -H "PRIVATE-TOKEN: $GITLAB_TOKEN" \
      -H "Content-Type: application/json" \
      -d '{"state_event": "close"}' \
      "$GITLAB_URL/api/v4/projects/$project_id/merge_requests/$mr_id")
    
    # Check if the request was successful
    local state=$(echo "$response" | grep -o '"state":"[^"]*"' | cut -d'"' -f4)
    local error_msg=$(echo "$response" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
    
    if [[ "$state" == "closed" ]]; then
      echo "✅ Successfully closed merge request !$mr_id"
      if [[ -n "$mr_url" ]]; then
        echo "🔗 $mr_url"
      fi
      return 0
    elif [[ -n "$error_msg" ]]; then
      echo "❌ Failed to close merge request !$mr_id"
      echo "Error: $error_msg"
      return 1
    elif [[ -z "$state" ]]; then
      echo "❌ Failed to close merge request !$mr_id"
      echo "Could not determine MR state from response"
      echo "Response: $response"
      return 1
    else
      echo "⚠️  Merge request !$mr_id is in state: $state"
      if [[ "$state" == "merged" ]]; then
        echo "💡 This MR is already merged and cannot be closed"
      elif [[ "$state" == "opened" ]]; then
        echo "💡 MR is still open - the close operation may have failed"
      fi
      if [[ -n "$mr_url" ]]; then
        echo "🔗 $mr_url"
      fi
      return 1
    fi
  }
  
  # Close multiple MRs
  local success_count=0
  local total_count=$#
  
  echo "🔒 Closing $total_count merge request(s)..."
  echo ""
  
  for mr_id in "$@"; do
    if close_single_mr "$mr_id"; then
      ((success_count++))
    fi
    echo ""
  done
  
  # Summary
  echo "📊 Results: $success_count/$total_count MRs closed successfully"
  
  if [[ $success_count -eq $total_count ]]; then
    echo "✅ All merge requests closed successfully!"
    return 0
  else
    echo "⚠️  Some merge requests failed to close"
    return 1
  fi
}

# Helper function to return to base branch (used by gito mr and gito back)
_return_to_base_branch() {
  local quiet_mode="${1:-false}"
  local current_branch=$(git symbolic-ref --short HEAD 2>/dev/null)
  
  if [[ -z "$current_branch" ]]; then
    if [[ "$quiet_mode" != "true" ]]; then
      echo "❌ Error: Could not determine current branch"
    fi
    return 1
  fi
  
  # Check if current branch has a recognized suffix using string manipulation
  local base_branch=""
  local suffix=""
  
  # Try to match known suffixes
  if [[ "$current_branch" == *-test ]]; then
    base_branch="${current_branch%-test}"
    suffix="test"
  elif [[ "$current_branch" == *-stage ]]; then
    base_branch="${current_branch%-stage}"
    suffix="stage"
  elif [[ "$current_branch" == *-prod ]]; then
    base_branch="${current_branch%-prod}"
    suffix="prod"
  elif [[ "$current_branch" == *-dev ]]; then
    base_branch="${current_branch%-dev}"
    suffix="dev"
  elif [[ "$current_branch" == *-hotfix ]]; then
    base_branch="${current_branch%-hotfix}"
    suffix="hotfix"
  fi
  
  # Try to switch to base branch if suffix was found
  if [[ -n "$base_branch" && -n "$suffix" ]]; then
    if [[ "$quiet_mode" != "true" ]]; then
      echo "🔄 Switching from $current_branch to $base_branch"
      echo "📍 Removing suffix: -$suffix"
    fi
    
    # Check if base branch exists
    if git show-ref --verify --quiet "refs/heads/$base_branch"; then
      if [[ "$quiet_mode" == "true" ]]; then
        git checkout "$base_branch" > /dev/null 2>&1
      else
        git checkout "$base_branch"
      fi
      if [[ $? -eq 0 ]]; then
        if [[ "$quiet_mode" != "true" ]]; then
          echo "✅ Successfully switched to: $base_branch"
        fi
        return 0
      else
        if [[ "$quiet_mode" != "true" ]]; then
          echo "❌ Failed to switch to: $base_branch"
        fi
        return 1
      fi
    else
      if [[ "$quiet_mode" != "true" ]]; then
        echo "❌ Base branch '$base_branch' does not exist locally"
        echo "💡 Available branches:"
        git branch --format="%(refname:short)" | grep -E "^$base_branch(-.*)?$" | head -5
      fi
      return 1
    fi
  fi
  
  # If no suffix found, try to switch to master or main
  for target_branch in master main; do
    if git show-ref --verify --quiet "refs/heads/$target_branch"; then
      if [[ "$current_branch" != "$target_branch" ]]; then
        if [[ "$quiet_mode" != "true" ]]; then
          echo "🔄 Switching from $current_branch to $target_branch"
        fi
        if [[ "$quiet_mode" == "true" ]]; then
          git checkout "$target_branch" > /dev/null 2>&1
        else
          git checkout "$target_branch"
        fi
        if [[ $? -eq 0 ]]; then
          if [[ "$quiet_mode" != "true" ]]; then
            echo "✅ Successfully switched to: $target_branch"
          fi
          return 0
        else
          if [[ "$quiet_mode" != "true" ]]; then
            echo "❌ Failed to switch to: $target_branch"
          fi
          return 1
        fi
      else
        # Already on target branch
        if [[ "$quiet_mode" != "true" ]]; then
          echo "✅ Already on $target_branch branch"
        fi
        return 0
      fi
    fi
  done
  
  # Neither suffix removal nor master/main switch worked
  if [[ "$quiet_mode" != "true" ]]; then
    echo "❌ Could not determine base branch to switch to"
    echo "💡 Current branch: $current_branch"
    echo "💡 Try manually switching to master/main:"
    echo "   git checkout master"
    echo "   git checkout main"
  fi
  return 1
}

# Switch back to base branch (remove suffix)
_gito_back() {
  _return_to_base_branch false
}

# Silent squash-merge branch into target (local only) with optional commit message
_gito_silent_merge() {
  local source_branch=""
  local target_branch="master"
  local custom_message=""
  local arg

  # Parse arguments
  for arg in "$@"; do
    case "$arg" in
      -m|--message)
        # Next argument is the message
        shift
        custom_message="$1"
        ;;
      --message=*)
        custom_message="${arg#*=}"
        ;;
      -m*)
        # Short form: -m"message" or -m'message'
        custom_message="${arg:2}"
        ;;
      --target=*)
        target_branch="${arg#*=}"
        ;;
      --help)
        echo "Usage: gito silent-merge <source-branch> [-m|--message \"msg\"] [--target=<branch>]"
        echo ""
        echo "  Squashes all NEW changes from <source-branch> into ONE commit on <target-branch>"
        echo "  Local only · No push · Author = current git user"
        echo ""
        echo "Options:"
        echo "  -m, --message \"text\"     Custom commit message (quoted)"
        echo "      --target=<branch>     Target branch (default: master)"
        echo ""
        echo "Examples:"
        echo "  gito silent-merge feature/auth"
        echo "  gito silent-merge bugfix-123 -m \"Fix user logout\""
        echo "  gito silent-merge release/v2 --target=main --message \"Release 2.0.0\""
        return 0
        ;;
      --target=*)
        target_branch="${arg#*=}"
        ;;
      -*)
        echo "Unknown option: $arg" >&2
        echo "Use --help for usage" >&2
        return 1
        ;;
      *)
        if [[ -z "$source_branch" ]]; then
          source_branch="$arg"
        else
          echo "Error: too many arguments" >&2
          return 1
        fi
        ;;
    esac
  done

  # Validations
  [[ -z "$source_branch" ]] && { echo "Error: source branch required" >&2; return 1; }
  git rev-parse --verify "$source_branch" >/dev/null 2>&1 || { echo "Error: source branch '$source_branch' not found" >&2; return 1; }
  git rev-parse --verify "$target_branch" >/dev/null 2>&1 || { echo "Error: target branch '$target_branch' not found" >&2; return 1; }

  local current_branch=$(git symbolic-ref --short HEAD 2>/dev/null)

  echo "Squashing new changes from '$source_branch' → '$target_branch'"

  git checkout "$target_branch" >/dev/null 2>&1 || { echo "Failed to checkout $target_branch" >&2; return 1; }

  # Optional: bring target up to date with remote
  git fetch origin "$target_branch" 2>/dev/null && git merge --ff-only "origin/$target_branch" 2>/dev/null || true

  # Squash merge
  git merge --squash "$source_branch" >/dev/null 2>&1 || {
    echo "Squash failed — probably conflicts" >&2
    echo "Resolve them manually on branch '$target_branch', then commit" >&2
    return 1
  }

  # Determine commit message
  if [[ -n "$custom_message" ]]; then
    local commit_msg="$custom_message"
    echo "Using custom message: $commit_msg"
  else
    local fallback_msg=$(git log "$source_branch" -1 --pretty=format:"%s" 2>/dev/null || echo "Squashed changes from $source_branch")
    local commit_msg="$fallback_msg"
    echo "Auto message: $commit_msg"
  fi

  # Commit with current user as both author and committer
  GIT_COMMITTER_NAME="$(git config user.name)" \
  GIT_COMMITTER_EMAIL="$(git config user.email)" \
  git commit -m "$commit_msg" >/dev/null || {
    echo "Failed to commit" >&2
    return 1
  }

  echo "Done: +1 squashed commit on '$target_branch'"
  [[ -n "$current_branch" && "$current_branch" != "$target_branch" ]] && git checkout "$current_branch" >/dev/null 2>&1

  return 0
}