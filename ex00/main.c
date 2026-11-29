/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   main.c                                             :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:35:09 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 16:16:39 by sakrungr         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

static int	valid_number(char *number)
{
	if (!number || !*number)
		return (0);
	while (*number)
	{
		if (!is_digit(*number))
			return (0);
		number++;
	}
	return (1);
}

static int	print_number(t_dict *dict, char *number)
{
	number = skip_zeroes(number);
	if (!convert(dict, number, 0))
	{
		write(1, "Dict Error\n", 11);
		return (0);
	}
	convert(dict, number, 1);
	write(1, "\n", 1);
	return (1);
}

static int	input_error(void)
{
	write(1, "Error\n", 6);
	return (0);
}

static int	read_numbers(t_dict *dict)
{
	char	*line;
	size_t	capacity;
	size_t	length;
	int		status;
	int		ok;

	capacity = 1024;
	line = malloc(capacity);
	if (!line)
		return (input_error());
	ok = 1;
	status = read_stdin_line(&line, &capacity, &length);
	while (status > 0)
	{
		if (ft_strlen(line) != length || !valid_number(line))
			ok = input_error();
		else if (!print_number(dict, line))
			ok = 0;
		status = read_stdin_line(&line, &capacity, &length);
	}
	free(line);
	if (status < 0)
		return (input_error());
	return (ok);
}

int	main(int argc, char **argv)
{
	t_dict	dict;
	char	*path;
	char	*number;
	int		ok;
	int		from_stdin;

	if (argc < 2 || argc > 3)
		return (!input_error());
	number = argv[argc - 1];
	from_stdin = ft_equal(number, "-");
	if (!from_stdin && !valid_number(number))
		return (!input_error());
	path = "numbers.dict";
	if (argc == 3)
		path = argv[1];
	ok = load_dict(&dict, path);
	if (!ok)
		write(1, "Dict Error\n", 11);
	else if (from_stdin)
		ok = read_numbers(&dict);
	else
		ok = print_number(&dict, number);
	free_dict(&dict);
	return (!ok);
}
