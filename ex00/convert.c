/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   convert.c                                          :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nitichaya <nitichaya@student.42.fr>        +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:35:27 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/29 13:37:15 by nitichaya        ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

#ifndef EXTENDED_FORMAT
# define EXTENDED_FORMAT 0
#endif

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

static int	emit_group(t_dict *dict, t_out *out, unsigned int n, size_t left)
{
	if (dict->german)
		return (de_chunk(dict, n, left, out));
	if (out->format_mode && !out->first)
	{
		out->separator = ", ";
		if (!left && n < 100)
			out->separator = " and ";
	}
	if (!convert_group(dict, n, out))
		return (0);
	if (left)
		return (emit(out, lookup_scale(dict, left)));
	return (1);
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
		if (n && !emit_group(dict, out, n, length))
			return (0);
		width = 3;
	}
	return (1);
}

int	convert(t_dict *dict, char *number, int print)
{
	t_out	out;

	out.separator = " ";
	out.print = print;
	out.first = 1;
	out.format_mode = EXTENDED_FORMAT;
	if (number[0] == '0')
		return (emit(&out, lookup_small(dict, 0)));
	return (convert_groups(dict, number, &out));
}
