@{
    # Add more models by appending entries here -- no script changes needed.
    # ModelName    : required, HuggingFace repo id ("org/model")
    # PostDownload : optional, a command template to display after download.
    #                Tokens $ModelPath, $BasePath, $CalibriTools are substituted.
    # LastDrive    : auto-updated by Download-Model-Select.ps1 with the drive
    #                letter last used as the target for this model.
    # SizeGB       : auto-updated by Download-Model-Select.ps1 with the disk
    #                space (GB) used by the downloaded model folder.
    Models = @(
        @{
            ModelName = "deepseek-ai/DeepSeek-V4-Flash-0731"
        }
        @{
            ModelName = "puwaer/DeepSeek-V4-Flash-0731-reap-150b"
        }
        @{
            ModelName    = "Justvugg/GLM-5.3-colibri-int4-g64"
            PostDownload = 'python "$CalibriTools\convert_olmoe_merged.py" --model "$ModelPath" --out "$BasePath\Models\Colibri"'
        }
        @{
            ModelName = "Qwen/Qwen3-Coder-30B-A3B-Instruct"
        }
    )
}
