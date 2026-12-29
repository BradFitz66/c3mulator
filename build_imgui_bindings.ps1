$ErrorActionPreference = 'Stop'

Push-Location -LiteralPath $PSScriptRoot
try {
	$package = Join-Path $PSScriptRoot 'lib\imgui.c3l'
	$build = 'build\imgui-native'

	cmake -S "$package\native" -B $build -G 'Visual Studio 17 2022' -A x64 "-DCMAKE_INSTALL_PREFIX=$package"
	if ($LASTEXITCODE -ne 0) { throw 'ImGui configuration failed.' }

	cmake --build $build --config Release --parallel
	if ($LASTEXITCODE -ne 0) { throw 'ImGui build failed.' }

	cmake --install $build --config Release
	if ($LASTEXITCODE -ne 0) { throw 'ImGui installation failed.' }

	c3c build
	if ($LASTEXITCODE -ne 0) { throw 'Emulator build failed.' }

	Write-Host 'ImGui bindings installed and emulator built.' -ForegroundColor Green
}
finally {
	Pop-Location
}