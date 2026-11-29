/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   read_file.c                                        :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:40:23 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 13:40:24 by nyorsang         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "rush.h"

static int	grow(char **data, size_t *capacity, size_t used)
{
	char	*next;
	size_t	i;

	if (*capacity > (size_t)-1 / 2)
		return (0);
	next = malloc(*capacity * 2);
	if (!next)
		return (0);
	i = 0;
	while (i < used)
	{
		next[i] = (*data)[i];
		i++;
	}
	free(*data);
	*data = next;
	*capacity *= 2;
	return (1);
}

static int	no_nulls(const char *data, size_t size)
{
	size_t	i;

	i = 0;
	while (i < size)
	{
		if (data[i] == '\0')
			return (0);
		i++;
	}
	return (1);
}

static int	fill(int fd, char **data, size_t capacity)
{
	size_t	used;
	ssize_t	count;

	used = 0;
	while (1)
	{
		if (used == capacity - 1 && !grow(data, &capacity, used))
			return (0);
		count = read(fd, *data + used, capacity - used - 1);
		if (count < 0)
			return (0);
		if (count == 0)
			break ;
		if (!no_nulls(*data + used, (size_t)count))
			return (0);
		used += (size_t)count;
	}
	(*data)[used] = '\0';
	return (1);
}

char	*read_file(const char *path)
{
	int		fd;
	char	*data;
	int		ok;

	fd = open(path, O_RDONLY);
	if (fd < 0)
		return (NULL);
	data = malloc(1024);
	ok = 0;
	if (data)
		ok = fill(fd, &data, 1024);
	if (close(fd) < 0)
		ok = 0;
	if (!ok)
	{
		free(data);
		return (NULL);
	}
	return (data);
}

int	read_stdin_line(char **data, size_t *capacity, size_t *length)
{
	char	c;
	ssize_t	count;

	*length = 0;
	count = read(STDIN_FILENO, &c, 1);
	while (count > 0 && c != '\n')
	{
		if (*length == *capacity - 1 && !grow(data, capacity, *length))
			return (-1);
		(*data)[*length] = c;
		(*length)++;
		count = read(STDIN_FILENO, &c, 1);
	}
	if (count < 0)
		return (-1);
	if (count == 0 && *length == 0)
		return (0);
	if (count > 0 && *length && (*data)[*length - 1] == '\r')
		(*length)--;
	(*data)[*length] = '\0';
	return (1);
}
