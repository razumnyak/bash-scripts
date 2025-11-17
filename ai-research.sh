# File merging functions
merge_files() {
    local output_file="$(pwd)/sourceCode.txt"
    local file_count=0
    local start_time=$(date +%s)
    local project_root=$(pwd)

    generate_structure "$@"

    : > "$output_file"

    for target_dir in "$@"; do
        base_dir=$(basename "$target_dir")
        
        if [ ! -d "$target_dir" ]; then
            echo "Предупреждение: Директория '$target_dir' не существует, пропускаем."
            continue
        fi

        echo "Начинаем обработку файлов в директории: $target_dir"

        cd "$target_dir"
        # Добавляем .go в список расширений
        find . -type f \( -name "*.php" -o -name "*.py" -o -name "*.js" -o -name "*.jsx" -o -name "*.ts" -o -name "*.tsx" -o -name "*.go" -o -name "*.html" -o -name "*.css" \) -print0 | while IFS= read -r -d '' file; do
            relative_path=${file#./}
            full_relative_path="$base_dir/$relative_path"
            
            if [ ! -s "$file" ]; then
                echo "Пропускаем пустой файл: $full_relative_path"
                continue
            fi
            
            extension="${file##*.}"
            case "$extension" in
              "js")   filetype="javascript" ;;
              "jsx")  filetype="react" ;;
              "ts")   filetype="typescript" ;;
              "tsx")  filetype="react-ts" ;;
              "go")   filetype="golang" ;;
              "html") filetype="html" ;;
              "css")  filetype="css" ;;
              *)      filetype="$extension" ;;
            esac

            
            echo "Обработка файла: $full_relative_path"
            
            echo "// ====== start [$filetype] $full_relative_path" >> "$output_file"
            echo "File size: $(stat -f %z "$file") bytes" >> "$output_file"
            echo "Last modified: $(stat -f %Sm "$file")" >> "$output_file"
            echo "======= */" >> "$output_file"
            cat "$file" >> "$output_file"
            
            echo "" >> "$output_file"
            echo "//----------------------------------------" >> "$output_file"
            echo "" >> "$output_file"

            ((file_count++))

            if ((file_count % 10 == 0)); then
                echo "Обработано файлов: $file_count"
            fi
        done
        cd "$project_root"
    done

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    echo "Обработка завершена."
    echo "Всего обработано файлов: $file_count"
    echo "Время выполнения: $duration секунд"
    echo "Все файлы были объединены в $output_file"
}

merge_php_files() {
    local target_dir="${1:-.}"
    local output_file="serviceArchitecutreOutput.txt"
    local file_count=0
    local start_time=$(date +%s)

    # Проверяем, существует ли указанная директория
    if [ ! -d "$target_dir" ]; then
        echo "Ошибка: Директория '$target_dir' не существует."
        return 1
    fi

    # Переходим в целевую директорию
    cd "$target_dir" || { echo "Ошибка: Не удалось перейти в директорию '$target_dir'."; return 1; }

    echo "Начинаем обработку файлов в директории: $target_dir"

    # Очищаем файл вывода, если он существует
    "" > "$output_file"

    # Находим все PHP файлы рекурсивно и обрабатываем их
    while IFS= read -r -d '' file; do
        echo "Обработка файла: $file"
        
        # Получаем относительный путь к файлу
        relative_path="${file#./}"
        
        # Записываем начальный разделитель
        echo "/** ====== start $relative_path ======= */" >> "$output_file"
        
        # Копируем содержимое файла
        cat "$file" >> "$output_file"
        
        # Записываем конечный разделитель
        echo "/** ======= end $relative_path ======= */" >> "$output_file"
        
        # Добавляем пустую строку для разделения файлов
        echo "" >> "$output_file"

        ((file_count++))

        # Выводим прогресс каждые 10 файлов
        if ((file_count % 10 == 0)); then
            echo "Обработано файлов: $file_count"
        fi
    done < <(find . -type f -name "*.php" -print0)

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    echo "Обработка завершена."
    echo "Всего обработано файлов: $file_count"
    echo "Время выполнения: $duration секунд"
    echo "Все PHP файлы из директории '$target_dir' были объединены в $output_file"
}

