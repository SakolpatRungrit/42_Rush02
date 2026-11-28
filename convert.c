/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   convert.c                                          :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:35:27 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 14:13:12 by nyorsang         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

unsigned int	group_number(char *number, size_t width)
{
	unsigned int	n;

	n = 0;
	while (width)
	{
		n = n * 10 + (*number - '0');
		number++;
		width--;
	}
	return (n);
}

int	convert_groups(t_dict *dict, char *number, t_out *out)
{
	size_t			length;
	size_t			width;
	unsigned int	n;

	length = ft_strlen(number);
	width = length % 3;
	if (!width)
		width = 3;
	while (length)
	{
		n = group_number(number, width);
		length -= width;
		number += width;
		if (n && !convert_group(dict, n, out))
			return (0);
		if (n && length && !emit(out, lookup_scale(dict, length)))
			return (0);
		width = 3;
	}
	return (1);
}

int	convert(t_dict *dict, char *number, int print)
{
	t_out	out;

	out.print = print;
	out.first = 1;
	if (number[0] == '0')
		return (emit(&out, lookup_small(dict, 0)));
	return (convert_groups(dict, number, &out));
}
