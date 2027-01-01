#!/bin/sh
# Đóng gói .mcpb. Phần Photoshop lấy từ kho BoToolPhotoshop đặt cạnh kho này (hoặc truyền đường dẫn).
set -e
cd "$(dirname "$0")"
cp "${1:-../../botoolphotoshop/MCP/photoshop.jsx}" claude-desktop/server/photoshop.jsx
npx -y @anthropic-ai/mcpb pack claude-desktop botool-sketchup.mcpb
