@{
    SchemaVersion = '1.0'
    Packages = @(
        # Override the public package without changing its other settings.
        @{ id='Anthropic.Claude'; excluded=$true }
        # Private-only packages follow all public packages in installation order.
        @{ id='ShareX.ShareX'; name='ShareX'; scope='machine'; excluded=$false }
        @{ id='Ollama.Ollama'; name='Ollama'; scope='machine'; excluded=$false }
        @{ id='ElementLabs.LMStudio'; name='LM Studio'; scope='machine'; excluded=$false }
    )
}
