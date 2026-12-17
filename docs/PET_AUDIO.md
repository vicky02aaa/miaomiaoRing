# 六只猫的互动声音

原录音为 Yair Haklai 的 [Audio file of cat meowing.ogg](https://commons.wikimedia.org/wiki/File:Audio_file_of_cat_meowing.ogg)，采用 [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)。本项目剪辑了六段不同音节，调整速度、滤波、降噪、淡入淡出与响度。pet0.wav 至 pet5.wav 均按同一许可提供，允许署名后分享并按相同许可改编。

安装 FFmpeg、NumPy、SciPy 后运行 `python tools/pet_samples.py Audio_file_of_cat_meowing.ogg` 复现。闹钟猫咪铃声与首页互动共用这六段不同音节的自然喵声，避免旧长音效带来的突兀感。
