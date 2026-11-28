/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   lookup.c                                           :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:36:08 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 13:36:09 by nyorsang         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

char	*lookup(t_dict *dict, const char *key)
{
	t_entry	*entry;

	entry = dict->head;
	while (entry)
	{
		if (ft_equal(entry->key, key))
			return (entry->value);
		entry = entry->next;
	}
	return (NULL);
}

char	*lookup_small(t_dict *dict, unsigned int n)
{
	char	key[4];
	int		i;

	i = 3;
	key[i] = '\0';
	key[--i] = '0' + n % 10;
	n /= 10;
	while (n && i > 0)
	{
		key[--i] = '0' + n % 10;
		n /= 10;
	}
	return (lookup(dict, key + i));
}

char	*lookup_scale(t_dict *dict, size_t zeroes)
{
	t_entry	*entry;
	size_t	i;

	entry = dict->head;
	while (entry)
	{
		if (entry->key[0] == '1')
		{
			i = 1;
			while (entry->key[i] == '0')
				i++;
			if (!entry->key[i] && i - 1 == zeroes)
				return (entry->value);
		}
		entry = entry->next;
	}
	return (NULL);
}
