# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC - Learn Linux for Work
#
# Linux-on-Mac compatibility edit for the speaker driver's cirrus_apple.h.
# Newer kernels (6.18.60+ stable and 7.4+) keep the HDA jack table as a linked
# list (kernel commit "ALSA: hda: Use linked list for jack table") instead of
# an snd_array. This rewrites the driver's three uses to match. It is applied
# only when the kernel's include/sound/hda_codec.h has 'jacktbl_used'.
s/struct hda_jack_tbl \*jack = codec->jacktbl\.list;/struct hda_jack_tbl *jack = codec->jacktbl;/
s/for (i = 0; i < codec->jacktbl\.used; i++, jack++)/for (; jack; jack = jack->next)/
s/jack = snd_array_new(&codec->jacktbl);/jack = ({ struct hda_jack_tbl *nj = kzalloc(sizeof(*nj), GFP_KERNEL); if (nj) { if (!codec->jacktbl) codec->jacktbl = nj; else codec->jacktbl_last->next = nj; codec->jacktbl_last = nj; codec->jacktbl_used++; } nj; });/
s/codec->jacktbl\.used/codec->jacktbl_used/g
