/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   utils.c                                            :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:40:00 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 13:40:01 by nyorsang         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

size_t	ft_strlen(const char *s)
{
	size_t	i;

	i = 0;
	while (s[i])
		i++;
	return (i);
}

int	ft_equal(const char *a, const char *b)
{
	while (*a && *a == *b)
	{
		a++;
		b++;
	}
	return (*a == *b);
}

int	is_digit(char c)
{
	return (c >= '0' && c <= '9');
}

char	*skip_zeroes(char *s)
{
	while (*s == '0' && s[1])
		s++;
	return (s);
}

int	emit(t_out *out, const char *word)
{
	if (!word)
		return (0);
	if (out->print)
	{
		if (!out->first)
			write(1, out->separator, ft_strlen(out->separator));
		write(1, word, ft_strlen(word));
	}
	out->first = 0;
	out->separator = " ";
	return (1);
}
