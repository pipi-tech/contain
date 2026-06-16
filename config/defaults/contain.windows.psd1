@{
    Version          = '0.1.0'
    DefaultBackend   = 'auto'
    WindowsMechanism = 'auto'
    LogLevel         = 'info'

    Wsl = @{
        DefaultDistro  = ''
        TimeoutSeconds = 30
    }

    Docker = @{
        Context        = 'default'
        TimeoutSeconds = 30
    }

    HyperV = @{
        DefaultHost    = 'localhost'
        TimeoutSeconds = 60
    }

    Check = @{
        RequiredTools  = @('pwsh')
        OptionalTools  = @('wsl.exe', 'docker.exe')
        OptionalModules = @('Hyper-V')
    }
}
