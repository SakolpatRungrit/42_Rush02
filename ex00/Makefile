NAME = rush-02
EXTENDED_NAME = rush-02-extended
CC = cc
CFLAGS = -Wall -Wextra -Werror
SRCS = main.c utils.c read_file.c dict.c lookup.c group.c convert.c \
	   german.c german_group.c
OBJS = $(SRCS:.c=.o)
EXTENDED_OBJS = $(filter-out convert.o,$(OBJS)) convert_extended.o

all: $(NAME)

extended: $(EXTENDED_NAME)

$(NAME): $(OBJS)
	$(CC) $(CFLAGS) $(OBJS) -o $(NAME)

$(EXTENDED_NAME): $(EXTENDED_OBJS)
	$(CC) $(CFLAGS) $(EXTENDED_OBJS) -o $(EXTENDED_NAME)

%.o: %.c rush.h
	$(CC) $(CFLAGS) -c $< -o $@

convert_extended.o: convert.c rush.h
	$(CC) $(CFLAGS) -DEXTENDED_FORMAT=1 -c $< -o $@

clean:
	rm -f $(OBJS) convert_extended.o

fclean: clean
	rm -f $(NAME) $(EXTENDED_NAME)

re: fclean all

.PHONY: all extended clean fclean re