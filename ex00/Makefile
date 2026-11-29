NAME = rush-02
BONUS_NAME = rush-02-bonus
CC = cc
CFLAGS = -Wall -Wextra -Werror
SRCS = main.c utils.c read_file.c dict.c lookup.c group.c convert.c
OBJS = $(SRCS:.c=.o)
BONUS_OBJS = $(filter-out convert.o,$(OBJS)) convert_bonus.o

all: $(NAME)

bonus: $(BONUS_NAME)

$(NAME): $(OBJS)
	$(CC) $(CFLAGS) $(OBJS) -o $(NAME)

$(BONUS_NAME): $(BONUS_OBJS)
	$(CC) $(CFLAGS) $(BONUS_OBJS) -o $(BONUS_NAME)

%.o: %.c rush.h
	$(CC) $(CFLAGS) -c $< -o $@

convert_bonus.o: convert.c rush.h
	$(CC) $(CFLAGS) -DRUSH_BONUS=1 -c $< -o $@

clean:
	rm -f $(OBJS) convert_bonus.o

fclean: clean
	rm -f $(NAME) $(BONUS_NAME)

re: fclean all

.PHONY: all bonus clean fclean re
