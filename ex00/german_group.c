/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   german_group.c                                     :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: ChatGPT                                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/29 14:20:00 by ChatGPT           #+#    #+#             */
/*   Updated: 2026/11/29 14:20:00 by ChatGPT          ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

int	de_piece(t_out *out, const char *word)
{
	if (!word)
		return (0);
	if (out->print)
		write(1, word, ft_strlen(word));
	return (1);
}

static int	de_unit(t_dict *dict, unsigned int n, size_t scale, t_out *out)
{
	char	*word;

	word = lookup_small(dict, n);
	if (word && n == 1 && ft_equal(word, "eins"))
	{
		if (scale >= 6)
			return (de_piece(out, "eine"));
		if (scale)
			return (de_piece(out, "ein"));
	}
	return (de_piece(out, word));
}

static int	de_tens(t_dict *dict, unsigned int n, size_t scale, t_out *out)
{
	if (n < 20)
		return (de_unit(dict, n, scale, out));
	if (n % 10)
	{
		if (!de_unit(dict, n % 10, 3, out) || !de_piece(out, "und"))
			return (0);
	}
	return (de_piece(out, lookup_small(dict, n / 10 * 10)));
}

int	de_group(t_dict *dict, unsigned int n, size_t scale, t_out *out)
{
	if (n >= 100)
	{
		if (!de_unit(dict, n / 100, 3, out))
			return (0);
		if (!de_piece(out, lookup_small(dict, 100)))
			return (0);
		n %= 100;
	}
	if (n)
		return (de_tens(dict, n, scale, out));
	return (1);
}
