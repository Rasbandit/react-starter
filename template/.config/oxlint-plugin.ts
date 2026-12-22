// Template-owned. Lint rules oxlint has none for, on in oxlint.base.json as kit/<name>.
import type { ESTree, Plugin, Rule } from "@oxlint/plugins";

const LOOPS = new Set([
  "ForStatement",
  "ForInStatement",
  "ForOfStatement",
  "WhileStatement",
  "DoWhileStatement",
]);
const FUNCTIONS = new Set(["ArrowFunctionExpression", "FunctionExpression", "FunctionDeclaration"]);
const PER_ITEM = new Set(["map", "forEach", "flatMap", "reduce", "filter"]);
const LAYOUT = new Set(["Stack", "Row"]);

/** True for the function in `items.map(function)`: it runs once per item. */
function runsPerItem(node: ESTree.Node): boolean {
  const call = node.parent;
  return (
    call?.type === "CallExpression" &&
    call.arguments[0] === node &&
    call.callee.type === "MemberExpression" &&
    call.callee.property.type === "Identifier" &&
    PER_ITEM.has(call.callee.property.name)
  );
}

/** True for the part of a loop that runs once, before the first round: what `for (const x of await request(...))` lists. */
function runsOnce(loop: ESTree.Node, part: ESTree.Node | undefined): boolean {
  return (
    ((loop.type === "ForOfStatement" || loop.type === "ForInStatement") && loop.right === part) ||
    (loop.type === "ForStatement" && loop.init === part)
  );
}

/** True when the node runs once per item. A function made in a loop (a click handler) runs later: it does not count. */
function isRepeated(node: ESTree.Node): boolean {
  let at: ESTree.Node | null = node;
  let from: ESTree.Node | undefined;
  while (at !== null) {
    if ((LOOPS.has(at.type) && !runsOnce(at, from)) || runsPerItem(at)) {
      return true;
    }
    if (FUNCTIONS.has(at.type)) {
      return false;
    }
    from = at;
    at = at.parent;
  }
  return false;
}

const noRequestPerItem: Rule = {
  create(context) {
    const requests = new Set(["fetch"]);
    return {
      ImportDeclaration(node) {
        if (!/(?:^|\/)http$/u.test(node.source.value)) {
          return;
        }
        for (const item of node.specifiers) {
          if (
            item.type === "ImportSpecifier" &&
            item.imported.type === "Identifier" &&
            item.imported.name === "request"
          ) {
            requests.add(item.local.name);
          }
        }
      },
      CallExpression(node) {
        if (
          node.callee.type === "Identifier" &&
          requests.has(node.callee.name) &&
          isRepeated(node)
        ) {
          context.report({
            node,
            message:
              "One request per item: ask for all of them in one request (a list of ids), and add that to the API if it has none.",
          });
        }
      },
    };
  },
};

const noTestId: Rule = {
  create(context) {
    const message =
      "Find it the way a person does: getByRole with its name, getByLabelText or getByText.";
    return {
      Identifier(node) {
        if (/^(?:get|query|find)(?:All)?ByTestId$/u.test(node.name)) {
          context.report({ node, message });
        }
      },
      JSXAttribute(node) {
        if (node.name.name === "data-testid") {
          context.report({ node, message });
        }
      },
    };
  },
};

function layoutName(node: ESTree.Node | undefined): string | undefined {
  if (node?.type !== "JSXElement" || node.openingElement.name.type !== "JSXIdentifier") {
    return undefined;
  }
  const { name } = node.openingElement.name;
  return LAYOUT.has(name) ? name : undefined;
}

const noNestedLayout: Rule = {
  create(context) {
    return {
      JSXElement(node) {
        const outer = layoutName(node);
        const [only, ...others] = node.children.filter(
          (child) => child.type !== "JSXText" || child.value.trim() !== "",
        );
        const inner = layoutName(only);
        const isPlain = node.openingElement.attributes.every(
          (prop) => prop.type === "JSXAttribute" && prop.name.name === "gap",
        );
        if (outer !== undefined && inner !== undefined && others.length === 0 && isPlain) {
          context.report({
            node,
            message: `This ${outer} lays out one ${inner} and adds nothing: remove it.`,
          });
        }
      },
    };
  },
};

const plugin: Plugin = {
  meta: { name: "kit" },
  rules: {
    "no-request-per-item": noRequestPerItem,
    "no-test-id": noTestId,
    "no-nested-layout": noNestedLayout,
  },
};
export default plugin;
