/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   rush.h                                             :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: nyorsang <marvin@42.fr>                    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2026/11/28 13:41:35 by nyorsang          #+#    #+#             */
/*   Updated: 2026/11/28 13:41:39 by nyorsang         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#ifndef RUSH_H
# define RUSH_H

# include <unistd.h>
# include <stdlib.h>
# include <fcntl.h>

typedef struct s_entry
{
	char			*key;
	char			*value;
	struct s_entry	*next;
}	t_entry;

typedef struct s_dict
{
	char	*data;
	t_entry	*head;
	int		german;
}	t_dict;

typedef struct s_out
{
	const char	*separator;
	int			print;
	int			first;
	int			format_mode;
}	t_out;

size_t	ft_strlen(const char *s);
int		ft_equal(const char *a, const char *b);
int		is_digit(char c);
char	*skip_zeroes(char *s);
char	*read_file(const char *path);
int		read_stdin_line(char **data, size_t *capacity, size_t *length);
int		load_dict(t_dict *dict, const char *path);
void	free_dict(t_dict *dict);
char	*lookup(t_dict *dict, const char *key);
char	*lookup_small(t_dict *dict, unsigned int n);
char	*lookup_scale(t_dict *dict, size_t zeroes);
int		emit(t_out *out, const char *word);
int		convert(t_dict *dict, char *number, int print);
int		convert_group(t_dict *dict, unsigned int n, t_out *out);

int		de_mode(const char *path);
int		value_width(const char *word, int german);
int		de_piece(t_out *out, const char *word);
int		de_group(t_dict *dict, unsigned int n, size_t scale, t_out *out);
int		de_chunk(t_dict *dict, unsigned int n, size_t scale, t_out *out);

#endif
