generate_structure() {
    local output_structure="$(pwd)/sourceStructure.txt"
    local project_root=$(pwd)
    local ollama_mode=false
    local dirs=()
    
    # Parse arguments
    for arg in "$@"; do
        if [[ "$arg" == "--ollama" ]]; then
            ollama_mode=true
        else
            dirs+=("$arg")
        fi
    done
    
    echo "Project Structure (generated: $(date))" > "$output_structure"
    echo "Root directory: $project_root" >> "$output_structure"
    echo "----------------------------------------" >> "$output_structure"
    echo "" >> "$output_structure"
    
    if $ollama_mode; then
        # Ollama mode - analyze files and generate DSL
        generate_ollama_dsl "${dirs[@]}" >> "$output_structure"
    else
        # Default mode - simple structure
        generate_simple_structure "${dirs[@]}" >> "$output_structure"
    fi
    
    echo "Structure file generated at: $output_structure"
}

generate_simple_structure() {
    for target_dir in "$@"; do
        if [ ! -d "$target_dir" ]; then
            echo "Directory '$target_dir' doesn't exist, skipping."
            continue
        fi
        
        echo "/$target_dir"
        print_directory_tree "$target_dir" "  "
        echo ""
    done
}

print_directory_tree() {
    local dir="$1"
    local indent="$2"
    
    # Process directories first
    find "$dir" -mindepth 1 -maxdepth 1 -type d \
        -not -path "*/\.*" \
        -not -path "*/node_modules" \
        -not -path "*/vendor" | sort | while read -r subdir; do
        echo "${indent}$(basename "$subdir")/"
        print_directory_tree "$subdir" "$indent  "
    done
    
    # Then process files
    find "$dir" -mindepth 1 -maxdepth 1 -type f \
        -not -path "*/\.*" | sort | while read -r file; do
        echo "${indent}$(basename "$file")"
    done
}

generate_ollama_dsl() {
    local file_analyses=""
    local project_name=$(basename "$(pwd)")
    
    # Analyze each file
    for target_dir in "$@"; do
        if [ ! -d "$target_dir" ]; then
            continue
        fi
        
        find "$target_dir" -type f \
            -not -path "*/\.*" \
            -not -path "*/node_modules/*" \
            -not -path "*/vendor/*" | while read -r file; do
            
            local relative_path="${file#./}"
            local file_content=$(cat "$file" 2>/dev/null || echo "")
            
            if [ -n "$file_content" ]; then
                local analysis=$(analyze_file_with_ollama "$file_content" "$relative_path")
                file_analyses="${file_analyses}${relative_path}|${analysis}\n"
            fi
        done
    done
    
    # Generate final DSL structure
    generate_final_dsl "$project_name" "$file_analyses" "$@"
}

analyze_file_with_ollama() {
    local content="$1"
    local filename="$2"
    
    local prompt="Analyze this file and generate a one-line DSL entry following this format:

FILENAME [tag1, tag2, tag3]

Rules for tags:
- Include framework/library names (e.g., express, jwt, react)
- Include design patterns (e.g., singleton, factory, observer)
- Include functional purpose (e.g., auth, validation, crud, cache)
- Include architectural role (e.g., controller, service, repository, middleware)
- Maximum 5 tags per file
- Tags should be lowercase, single words or common abbreviations

Output only the DSL line, nothing else.

File: $filename
File content:
$content"
    
    # Call ollama and extract tags
    local response=$(echo "$prompt" | ollama run llama3.2 2>/dev/null)
    local tags=$(echo "$response" | grep -oP '\[.*?\]' | head -1)
    
    echo "${tags:-[unanalyzed]}"
}

generate_final_dsl() {
    local project_name="$1"
    local file_analyses="$2"
    shift 2
    
    # Detect stack
    local stack=$(detect_project_stack "$@")
    
    echo "project: $project_name"
    echo "stack: $stack"
    echo ""
    
    # Generate directory structure with file analyses
    for target_dir in "$@"; do
        if [ ! -d "$target_dir" ]; then
            continue
        fi
        
        echo "/$target_dir"
        print_dsl_tree "$target_dir" "  " "$file_analyses"
    done
    
    echo ""
    echo "relations:"
    # Basic relation detection - can be enhanced
    echo "  # Relations would be detected based on imports/dependencies"
}

print_dsl_tree() {
    local dir="$1"
    local indent="$2"
    local analyses="$3"
    
    # Process directories
    find "$dir" -mindepth 1 -maxdepth 1 -type d \
        -not -path "*/\.*" \
        -not -path "*/node_modules" \
        -not -path "*/vendor" | sort | while read -r subdir; do
        
        local dir_name=$(basename "$subdir")
        local dir_desc=$(get_directory_description "$subdir")
        echo "${indent}${dir_name}/ -> ${dir_desc}"
        print_dsl_tree "$subdir" "$indent  " "$analyses"
    done
    
    # Process files
    find "$dir" -mindepth 1 -maxdepth 1 -type f \
        -not -path "*/\.*" | sort | while read -r file; do
        
        local filename=$(basename "$file")
        local relative_path="${file#./}"
        local tags=$(echo -e "$analyses" | grep "^${relative_path}|" | cut -d'|' -f2)
        
        if [ -z "$tags" ]; then
            tags="[unanalyzed]"
        fi
        
        echo "${indent}${filename} ${tags}"
    done
}

get_directory_description() {
    local dir="$1"
    local dirname=$(basename "$dir")
    
    # Simple heuristics for common directories
    case "$dirname" in
        "src") echo "source code" ;;
        "test"|"tests") echo "test files" ;;
        "config") echo "configuration" ;;
        "controllers") echo "request handlers" ;;
        "models") echo "data models" ;;
        "services") echo "business logic" ;;
        "utils"|"helpers") echo "utility functions" ;;
        "middleware") echo "request middleware" ;;
        "routes") echo "routing definitions" ;;
        "components") echo "ui components" ;;
        "views") echo "view templates" ;;
        "public"|"static") echo "static assets" ;;
        "migrations") echo "database migrations" ;;
        *) echo "module" ;;
    esac
}

detect_project_stack() {
    local stack="["
    local found_first=false
    
    # Check for common project files
    for target_dir in "$@"; do
        if [ -f "$target_dir/package.json" ] || [ -f "package.json" ]; then
            $found_first && stack="${stack}, "
            stack="${stack}nodejs"
            found_first=true
        fi
        if [ -f "$target_dir/composer.json" ] || [ -f "composer.json" ]; then
            $found_first && stack="${stack}, "
            stack="${stack}php"
            found_first=true
        fi
        if [ -f "$target_dir/go.mod" ] || [ -f "go.mod" ]; then
            $found_first && stack="${stack}, "
            stack="${stack}golang"
            found_first=true
        fi
        if [ -f "$target_dir/requirements.txt" ] || [ -f "requirements.txt" ]; then
            $found_first && stack="${stack}, "
            stack="${stack}python"
            found_first=true
        fi
    done
    
    stack="${stack}]"
    echo "$stack"
}




generate_structure() {
    local output_structure="$(pwd)/sourceStructure.txt"
    local project_root=$(pwd)
    
    echo "Project Structure (generated: $(date))" > "$output_structure"
    echo "Root directory: $project_root" >> "$output_structure"
    echo "----------------------------------------" >> "$output_structure"
    echo "" >> "$output_structure"
    
    for target_dir in "$@"; do
        if [ ! -d "$target_dir" ]; then
            echo "Directory '$target_dir' doesn't exist, skipping structure generation." >> "$output_structure"
            continue
        fi

        echo "Structure for: $target_dir" >> "$output_structure"
        echo "" >> "$output_structure"

        if command -v tree >/dev/null 2>&1; then
            tree -I "node_modules|vendor|.git" "$target_dir" >> "$output_structure"
        else
            find "$target_dir" -not -path "*/\.*" -not -path "*/node_modules/*" -not -path "*/vendor/*" | sed -e "s/[^-][^\/]*\// |--/g" -e "s/|\([^ ]\)/| \1/g" >> "$output_structure"
        fi

        echo "" >> "$output_structure"
        echo "----------------------------------------" >> "$output_structure"
        echo "" >> "$output_structure"
    done

    echo "Structure file generated at: $output_structure"
}