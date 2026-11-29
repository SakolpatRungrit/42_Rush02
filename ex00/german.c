/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   german.c                                           :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: sakrungr <sakrungr@student.42.fr>          +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/29 14:20:00 by sakrungr          #+#    #+#             */
/*   Updated: 2026/11/29 21:10:00 by sakrungr         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

int	de_mode(const char *path)
{
	const char	*name;

	name = path;
	while (*path)
	{
		if (*path == '/')
			name = path + 1;
		path++;
	}
	if (ft_equal(name, "numbers.de.dict"))
		return (1);
	if (ft_equal(name, "numbers.de.ascii.dict"))
		return (2);
	return (0);
}

int	value_width(const char *word, int german)
{
	unsigned char	c;
	unsigned char	next;

	c = (unsigned char)*word;
	if (c >= 32 && c <= 126)
		return (1);
	if (german != 1 || c != 195)
		return (0);
	next = (unsigned char)word[1];
	if (next == 132 || next == 150 || next == 156 || next == 159
		|| next == 164 || next == 182 || next == 188)
		return (2);
	return (0);
}

static int	de_scale(t_dict *dict, unsigned int n, size_t scale, t_out *out)
{
	char	*word;
	size_t	len;

	word = lookup_scale(dict, scale);
	if (!word)
		return (0);
	if (scale == 3)
	{
		out->first = 1;
		return (de_piece(out, word));
	}
	if (!de_piece(out, " ") || !de_piece(out, word))
		return (0);
	if (n == 1)
		return (1);
	len = ft_strlen(word);
	if (word[len - 1] == 'e')
		return (de_piece(out, "n"));
	return (de_piece(out, "en"));
}

int	de_chunk(t_dict *dict, unsigned int n, size_t scale, t_out *out)
{
	if (!emit(out, "") || !de_group(dict, n, scale, out))
		return (0);
	if (scale)
		return (de_scale(dict, n, scale, out));
	return (1);
}
