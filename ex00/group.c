/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   group.c                                            :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nitichaya <nitichaya@student.42.fr>        +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:35:43 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/29 13:15:57 by nitichaya        ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

static int	convert_tens(t_dict *dict, unsigned int n, t_out *out)
{
	if (n < 20)
		return (emit(out, lookup_small(dict, n)));
	if (!emit(out, lookup_small(dict, n / 10 * 10)))
		return (0);
	if (n % 10 == 0)
		return (1);
	if (out->format_mode)
		out->separator = "-";
	return (emit(out, lookup_small(dict, n % 10)));
}

int	convert_group(t_dict *dict, unsigned int n, t_out *out)
{
	if (n >= 100)
	{
		if (!emit(out, lookup_small(dict, n / 100)))
			return (0);
		if (!emit(out, lookup_small(dict, 100)))
			return (0);
		n %= 100;
		if (n && out->format_mode)
			out->separator = " and ";
	}
	if (n)
		return (convert_tens(dict, n, out));
	return (1);
}
