[Zauberer on GitHub Pages — planned playable build](https://stbange.github.io/zauberer/)

# Zauberer

You wake in the highest room of a cold tower. Beyond the frost on the window lies a village whose history already touches yours. For now, the hearth is out, the water is cold and the instrument you need belongs to someone else.

Zauberer is a first-person game about mages racing for power in a medieval world. Its opening question is what you want that power for. Its daily question is what you can find out with the tools on your bench. Ordinary science carries across campaigns. Each new world gives each exact magical effect one discoverable procedure. A spell can warm a vessel in sight for seconds. Keeping a distant hearth warm all night is a different discovery.

## Design and implementation

The project is in design. The Pages link above is the destination for the first playable release.

- Read the opening, the magical arts and the proposed campaign rules in the [game and technical design](openspec/changes/establish-zauberer-campaign/design.md).
- Follow the build order, dependencies and playable acceptance tests in the [implementation plan](openspec/changes/establish-zauberer-campaign/tasks.md).
- Review the [OpenSpec proposal](openspec/changes/establish-zauberer-campaign/proposal.md) and its [behaviour specifications](openspec/changes/establish-zauberer-campaign/specs).

Validate the proposal from the repository root with OpenSpec 2.2.0.

```sh
npx --yes @fission-ai/openspec@2.2.0 validate establish-zauberer-campaign --strict
```

The target is C11, SDL3 and OpenGL with external Lua 5.1, running on Windows, Linux, macOS, the web and WebXR. Source and deployment use `main`. [Upstream engine](https://github.com/stbange/engine)

Original code uses MIT. Original visual art and audio use CC BY 4.0. [Code license](LICENSE) · [Art license](LICENSE-ART.md)
