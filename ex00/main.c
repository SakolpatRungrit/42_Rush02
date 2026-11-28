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

int	valid_number(char *number)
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

void	check_up(int ok, char *number, t_dict *dict)
{
	if (ok)
	{
		convert(dict, number, 1);
		write(1, "\n", 1);
	}
	else
		write(1, "Dict Error\n", 11);
}

int	main(int argc, char **argv)
{
	t_dict	dict;
	char	*path;
	char	*number;
	int		ok;

	if (argc < 2 || argc > 3 || !valid_number(argv[argc - 1]))
	{
		write(1, "Error\n", 6);
		return (1);
	}
	path = "numbers.dict";
	if (argc == 3)
		path = argv[1];
	number = skip_zeroes(argv[argc - 1]);
	ok = load_dict(&dict, path);
	if (ok)
		ok = convert(&dict, number, 0);
	check_up(ok, number, &dict);
	free_dict(&dict);
	return (!ok);
}
