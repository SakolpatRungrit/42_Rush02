/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   dict.c                                             :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:39:33 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 13:39:35 by nyorsang         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

static int	add_entry(t_dict *dict, char *key, char *value)
{
	t_entry	*entry;

	key = skip_zeroes(key);
	if (lookup(dict, key))
		return (0);
	entry = malloc(sizeof(t_entry));
	if (!entry)
		return (0);
	entry->key = key;
	entry->value = value;
	entry->next = dict->head;
	dict->head = entry;
	return (1);
}

static int	parse_value(t_dict *dict, char *key, char *value)
{
	char	*end;
	int		width;

	while (*value == ' ')
		value++;
	end = value;
	while (*end)
	{
		width = value_width(end, dict->german);
		if (!width)
			return (0);
		end += width;
	}
	while (end > value && end[-1] == ' ')
		end--;
	*end = '\0';
	if (!*value)
		return (0);
	return (add_entry(dict, key, value));
}

static int	parse_line(t_dict *dict, char *line)
{
	char	*end;
	char	*colon;

	if (!*line)
		return (1);
	end = line;
	while (*end == ' ')
		end++;
	if (!*end)
		return (1);
	if (!is_digit(*line))
		return (0);
	end = line;
	while (is_digit(*end))
		end++;
	colon = end;
	while (*colon == ' ')
		colon++;
	if (*colon != ':')
		return (0);
	*end = '\0';
	return (parse_value(dict, line, colon + 1));
}

int	load_dict(t_dict *dict, const char *path)
{
	char	*line;
	char	*end;

	dict->head = NULL;
	dict->german = de_mode(path);
	dict->data = read_file(path);
	if (!dict->data)
		return (0);
	line = dict->data;
	while (*line)
	{
		end = line;
		while (*end && *end != '\n')
			end++;
		if (*end != '\n')
			return (0);
		*end = '\0';
		if (!parse_line(dict, line))
			return (0);
		line = end + 1;
	}
	return (dict->head != NULL);
}

void	free_dict(t_dict *dict)
{
	t_entry	*next;

	while (dict->head)
	{
		next = dict->head->next;
		free(dict->head);
		dict->head = next;
	}
	free(dict->data);
	dict->data = NULL;
}
