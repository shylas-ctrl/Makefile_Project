#! /bin/bash

# usage: ./setup.sh /home/tvirgo/cs2080/lab14
DIR=$1

# extracts files from archives and fetches the book title
# replaces newlines with spaces so chapters are formatted correctly for make var
title_file=$(cat "$DIR/book_title.txt" | sed 's/ /_/g' | sed 's/"//g' )
typos=$(tar -xvf "$DIR/typos.tar.gz" | tr '\n' ' ')
chapters=$(tar -xvf "$DIR/chapters.tar.gz" | tr '\n' ' ')
chapters_updated=$(tar -xvf "$DIR/chapters.tar.gz" | tr '\n' ' ' | sed 's/.prf/.modC/g')	# has .modC files instead of .prf

echo $chapters_updated | sed 's/ /\n/g' | tee chapters.txt > /dev/null 
echo $typos | tee typos.txt > /dev/null

# make volumes array to put chapters in correct volumes 
declare -A volumes

rm -f full_typo.txt	# clean up (make sure doesn't already exist)
# get all typo.txt files into one typo.txt file
while read  typo; do
	gawk 1 $typo
done < typos.txt > full_typo.txt

#initialize variables to be used in while read loop
count=0
volume_count=1
chapters_remaining=$(wc -l < chapters.txt)
chapters_per_volume=3

# set IFS to newline and add chapters to respective volume slots in volume array
while IFS='\n' read chapter; do
        volumes[$volume_count]+="$chapter "	
       	(( count++ ))
	(( chapters_remaining-- ))
	
	# if there are 3 chapters in the volume, volume number increments to fill next one
	if (( count % chapters_per_volume == 0 )); then
		(( volume_count++ ))
		
		# if on 3rd chapter of volume and there are 4 chapters remaining, it splits the last 4 chapters into 2 different volumes
		if (( chapters_remaining == 4 )); then
			chapters_per_volume=2
		fi
	fi

done < chapters.txt

# prints out a makefile variable for each volume
for key in "${!volumes[@]}"; do
	printf "VOLUME%s = ${volumes[$key]}\n" "$key" 
done > config.mk

for key in "${!volumes[@]}"; do
	name=$( printf "volume%s.vol" "$key" )
	echo $name >> vol_files.txt
done 

echo "VOLUMES = $( cat vol_files.txt | tr '\n' ' ' ) " >> config.mk
echo "TITLE = $title_file"  >> config.mk
echo "CHAPTERS = $chapters"  >> config.mk
echo "TYPOS = full_typo.txt"  >> config.mk
echo "CHAPTERS_UPDATED = $chapters_updated"  >> config.mk

while read typo; do
	rm $typo
done < typos.txt

rm chapters.txt #test
rm typos.txt
rm vol_files.txt
cat config.mk
