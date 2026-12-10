LIB = . ./edit_lib.sh

# includes title, volumes, volumes with chapters
include config.mk

PRINT = echo
ARCHIVE = tar -czf

# functions
REPLACE = replace_words
BUILD_VOLUME = build_volume
DUODECIMAL = convert_chapter_numbers
FORMAT = reformat_page_nums
BOOK = $(TITLE).tar.gz
REMOVE = rm -f 

# rules
all: $(BOOK)

$(BOOK): $(VOLUMES)
	@ $(PRINT) "Build $@"
	@ $(ARCHIVE) $@ $^

chapter%.modA: chapter%.prf
	@ $(PRINT) "Edit $@"
	@ $(LIB) && $(REPLACE) $(TYPOS) $< > $@

chapter%.modB: chapter%.modA
	@ $(PRINT) "Edit $@"
	@ $(LIB) && $(DUODECIMAL) < $< > $@

chapter%.modC: chapter%.modB
	@ $(PRINT) "Edit $@"
	@ $(LIB) && $(FORMAT) < $< > $@

volume%.vol: 
	@ $(PRINT) "Build $@ into volume"
	@ $(LIB) && $(BUILD_VOLUME) $@ $(VOLUME$*)

$(VOLUMES): $(CHAPTERS_UPDATED)

.PHONY: all clean 

clean: 
	@ $(PRINT) "Removing files"
	@ $(REMOVE) $(CHAPTERS) $(TYPOS) $(CHAPTERS_UPDATED) $(VOLUMES) $(BOOK) config.mk 


