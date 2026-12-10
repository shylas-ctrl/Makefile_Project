#! /bin/bash

: << HEADING
Author: Shyla Salmon
Summary: Library of functions that edit and analyze draft chapters for a book
The functions will:
- Unpack an archive of book chapters
- Correct typos
- Convert chapter numbers from Roman to Doudecimal Arabic numerals
- Check sequence of page numbers
- Reformat page numbers
Functions:
get_proof_chapters archive_file dir -- Extracts the content of the archive file into the working directory
replace_words file -- Given a file of words to be edited out, find and replace every word and output count of replacements
roman_character_to_arabic roman_char -- Converts one roman numeral to an Arabic number
roman_number_to_arabic numeral_str -- Converts a roman number of one or more characters to its Arabic equivalent
convert_chapter_numbers -- Replaces chapter numbers (which are roman) with their to quinary (base 5) Arabic equivalents
first_last_pages file -- Outputs the first and last page numbers of a chapter to a data file
reformat_page_nums -- Convert all the page numbers to this format: Page --- xx
HEADING

###################################
# Extracts the content of the archive file into the working directory
# Arguments:
# 1: Name of archive file containing proof chapters
# 2: Name of working directory to unpack the chapters into
# Outputs:
# Output to stdout: Count of number of .prf files that have been unpacked
# Output to stderr: “Error: working directory <name> not found”
# “Error: archive file <name> not found”

function get_proof_chapters {
	local archive_file="$1" 
	local target_dir="$2"
	local errors=0

	if [ ! -d "$target_dir" ]; then
		echo "Error: Working directory $workdir not found" >&2
		errors=1

	fi

	if [ ! -f "$archive_file" ]; then 
		echo "Error: Archive file $archive_file not found" >&2 
		errors=1

	fi

	if [ "$errors" -ne 0 ]; then
		return 1

	fi

	if ! tar -xf "$archive_file" -C "$target_dir" 2>/dev/null; then
		return 1
	fi

	tar -tf "$archive_file" | grep -c '\.prf$'

	return 0
}

###################################
# Given a file of words to be edited out, and their replacements
# - find and replace every word
# - output a count of the number of replacements made for each word
# Arguments:
# 1: Replacements file containing words or phrases to remove and their
# replacements, one pair per line
# Outputs:
# Output to stdout: The entire chapter, with corrections applied

function replace_words {
	local rep_file="$1"
	temp_file=$(mktemp --suffix=.sed)

	gawk '
		BEGIN { FS = "," }
		
		{ printf "s/%s/%s/g\n", $1, $2 }

		END {}
	' "$rep_file" >> "$temp_file"

	while IFS= read -r line; do
		echo "$line" | sed -f "$temp_file"

	done < $2 

	rm "$temp_file"
		
}

###################################
# Converts one roman numeral to an Arabic number
# Arguments:
# 1: One of the characters: I V X L C D M
# Outputs:
# Output to stdout: The Arabic value of the roman character

function roman_character_to_arabic {
	local roman_char=${1^^}
	
	case $roman_char in
		I ) 
			echo 1 
			;;
		V ) 
			echo 5 
			;;
		X ) 
			echo 10 
			;;
		L ) 
			echo 50 
			;;
		C ) 
			echo 100 
			;;
		D ) 
			echo 500 
			;;
		M ) 
			echo 1000 
			;;
		* ) 
			echo "Error E211009: Invalid roman character" >&2
			return 1
			;;
	esac
	return $?
}

###################################
# Converts a roman number of one or more characters to its Arabic
# equivalent
# Arguments:
# 1: A string of roman numerals. E.g. XXIV
# Outputs:
# Output to stdout: The Arabic value of the roman number. E.g., 24

function roman_number_to_arabic {
	local roman_num=$1
	local length=$(( ${#roman_num} - 1 ))
	local last_char=${roman_num:length:1}
	local total=$(roman_character_to_arabic "$last_char")
	local previous=$total

	for (( i = length - 1; i >= 0; i-- )); do
		char=${roman_num:i:1}
		current=$(roman_character_to_arabic "$char")
		if (( current < previous )); then
			(( total -= current ))
		else
			(( total += current ))
		fi
		previous=$current
	done

	echo "$total"
	return $?
}
 


###################################
# Replaces chapter numbers (which are roman) with their to Duodecimal (base 12) Arabic equivalents.
# Outputs:
# Output to stdout: The entire chapter, with conversions applied

function convert_chapter_numbers {
	local regex_match='^.*CHAPTER +[ivxlcdmIVXLCDM]+.*$'
	local line
	local match_var
	local roman_var
	local arabic_var

	while IFS= read -r line || [[ -n $line ]]; do
		match_var=$(echo "$line" | grep -E -o "$regex_match")
		if [[ -n $match_var ]]; then
			
			roman_var="${match_var#*[rR]}"
			roman_var="${roman_var// /}"
			roman_var="${roman_var%.*}"
			arabic_var=$(roman_number_to_arabic "$roman_var")
			arabic_var=$(echo "obase=12; $arabic_var" | bc)
			line=$(echo "$line" | sed "s/$roman_var/$arabic_var/" | sed -E "s/ +/ /") 
			
		fi
		echo "$line"
	done
	return $?
}


###################################
# Outputs the first and last page numbers of a chapter to a data file
# Arguments:
# 1: Name of data file
# Outputs:
# Output to stdout: The entire chapter
# Output to data file: first_page,last_page
# Output to stderr: "First-last-page error: missing pages"

function first_last_pages {
	local target_file=$1
	gawk -v out_file=$target_file '
		BEGIN { n = 1
       			FS="[ \\]]"	
		}

		{ print $0 }

	
		/\[Pg [0-9]+\]/ { page_numbers[n] = $2; n++ }

		END { 
			if (n == 1) {
				print "First-last-page error: missing pages" >> /dev/stderr
				exit 1
			}
			
			asort( page_numbers )
			last = length ( page_numbers )
			print page_numbers[1] "," page_numbers[ last ] >> out_file
		} 
	' 

	return $?
}

###################################
# Convert all the page numbers to this format: Page --- xx
# Raw files have page numbers in this format: [Pg xx]
# Page numbers are always on a line of their own
# Outputs:
# Output to stdout: The entire chapter, with page numbers reformatted
# Output to stderr: None

function reformat_page_nums {
	while IFS= read -r line; do
		echo "$line" | grep -Eq '\[Pg [0-9]+\]'
		if [[ $? -eq 0 ]]; then
			echo "$line" | sed 's/\[Pg/Page ---/' | sed 's/\]//'
		else
			echo "$line"
		fi
	done
}


function build_volume {
        local volume=$1
	shift

	cat "$@" > "$volume"
	return $?
}




