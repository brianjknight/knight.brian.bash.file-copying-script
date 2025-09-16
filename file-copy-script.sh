#!/bin/bash

# Function to get user input for a yes/no question
# $1: The prompt to display
get_yes_no_input() {
    while true; do
        read -p "$1 (y/n): " yn
        case $yn in
            [Yy]* ) return 0;; # Return 0 for 'yes'
            [Nn]* ) return 1;; # Return 1 for 'no'
            * ) echo "Please answer yes or no.";;
        esac
    done
}

# --- User Input Section ---

# Get source and destination directories
read -p "Enter source directory (press Enter for current directory): " source_dir
source_dir=${source_dir:-"."} # Use current directory if input is empty

read -p "Enter destination directory (press Enter for './renamed-files'): " dest_dir
dest_dir=${dest_dir:-"./renamed-files"} # Use a default directory if input is empty

# Get other options
get_yes_no_input "Search files recursively in subdirectories?"
recursive=$?

get_yes_no_input "Copy all files(y), or only a specific file type(n)?"
copy_all=$?

# Get file extension from the user if they choose not to copy all files
if [ "$copy_all" -eq 1 ]; then
    read -p "Provide file extension (e.g., .jpg, .txt): " ext
    ext_lower=$(echo "${ext}" | tr '[:upper:]' '[:lower:]')
fi

# Get option to add prefix
get_yes_no_input "Add a prefix to the new filenames?"
add_prefix=$?

if [ "$add_prefix" -eq 0 ]; then
    read -p "Enter filename prefix: " prefix
fi

# Get option to add suffix
get_yes_no_input "Add a suffix to the new filenames?"
add_suffix=$?
if [ "$add_suffix" -eq 0 ]; then
    read -p "Enter filename suffix: " suffix
fi

# Get option to add incremental number
get_yes_no_input "Add an incremental number to the new filenames?"
add_num=$?

# Get option to retain original filename
get_yes_no_input "Keep the original filename in the new name?"
keep_original_name=$?

# Get option to overwrite files
get_yes_no_input "Overwrite existing files in the destination?"
overwrite=$?

# Create the destination directory if it doesn't exist
mkdir -p "${dest_dir}"

# --- File Processing Section ---

counter=0

# Determine the find command based on user choice (recursive or not)
if [ "$recursive" -eq 0 ]; then
    # Exclude the destination directory when searching recursively
    find_command="find \"${source_dir}\" -type f -not -path \"${dest_dir}/*\""
else
    # For non-recursive, we only search the top level, so no exclusion needed here
    find_command="find \"${source_dir}\" -type f -maxdepth 1"
fi

# Use process substition to iterate files in find_command retaining access to counter variable
while read -r file; do
    
    # Condition to check for file type
    should_copy=false
    if [ "$copy_all" -eq 0 ]; then
        should_copy=true
    else
        # Get the file's extension in lowercase, including the dot
        file_ext_lower=$(echo ".${file##*.}" | tr '[:upper:]' '[:lower:]')
        if [[ "${file_ext_lower}" == "${ext_lower}" ]]; then
            should_copy=true
        fi
    fi

    if [ "$should_copy" == true ]; then
        # Build the new filename components
        file_name="${file##*/}"       # Original filename with extension
        base_name="${file_name%.*}"   # Original filename without extension
        original_ext="${file_name##*.}" # Original extension without the dot

        renamed_file=""

        # Add prefix if requested
        if [ "$add_prefix" -eq 0 ]; then
            renamed_file+="${prefix}"
        fi

        # Conditionally add the original filename
        if [ "$keep_original_name" -eq 0 ]; then
             if [ -n "$renamed_file" ]; then
                renamed_file+="-${base_name}"
            else
                renamed_file+="${base_name}"
            fi
        fi

        # Add suffix if requested
        if [ "$add_suffix" -eq 0 ]; then
            renamed_file+="-${suffix}"
        fi

        # Add incremental number if requested
        if [ "$add_num" -eq 0 ]; then
            renamed_file+="${counter}"
        fi

        # Remove any leading or trailing dashes
        renamed_file=${renamed_file#-}
        renamed_file=${renamed_file%-}

        # Append extension
        renamed_file+=".${original_ext}"

        # Determine the cp command based on overwrite option
        cp_options=""
        if [ "$overwrite" -eq 0 ]; then
            # The `-f` flag forces overwriting
            cp_options="-f"
        else
            # The `-n` flag prevents overwriting
            cp_options="-n"
        fi

        # Copy the file to the destination with the new name and options
        cp $cp_options "${file}" "${dest_dir}/${renamed_file}"

        # Increment successfully copied file count
        if [ $? -eq 0 ]; then
            counter=$((counter + 1))
        fi
    fi
done < <(eval "$find_command")

echo "-------------------------------------"
echo "File processing complete. Copied ${counter} files to ${dest_dir}."