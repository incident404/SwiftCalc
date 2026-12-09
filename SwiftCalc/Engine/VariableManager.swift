import Foundation

// MARK: - RowInput

/// Represents a single calculation row's parsed data.
public struct RowInput {
    public let id: UUID
    public let expression: String

    public init(id: UUID, expression: String) {
        self.id = id
        self.expression = expression
    }
}

// MARK: - RowResult

/// The result of evaluating a single row.
public struct RowResult {
    public let id: UUID
    public let result: Result<Decimal, CalcError>

    /// If this row declares a variable, its name.
    public let declaredVariable: String?
}

// MARK: - VariableManager

/// Manages variable declarations, dependency graph, cycle detection,
/// and coordinated recalculation of all rows.
public final class VariableManager {

    public init() {}

    /// Recalculate all rows from scratch.
    ///
    /// - Returns: one `RowResult` per input row, in the same order.
    public func recalculateAll(rows: [RowInput]) -> [RowResult] {
        // Phase 1: Parse all expressions
        var parsed: [(id: UUID, expression: String, ast: ASTNode?)] = []
        var parseErrors: [UUID: CalcError] = [:]

        for row in rows {
            let trimmed = row.expression.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                parsed.append((row.id, row.expression, nil))
                continue
            }
            do {
                var lexer = Lexer(trimmed)
                let tokens = try lexer.tokenize()
                var parser = Parser(tokens: tokens)
                let ast = try parser.parse()
                parsed.append((row.id, row.expression, ast))
            } catch let error as CalcError {
                parseErrors[row.id] = error
                parsed.append((row.id, row.expression, nil))
            } catch {
                parseErrors[row.id] = .syntaxError(error.localizedDescription)
                parsed.append((row.id, row.expression, nil))
            }
        }

        // Phase 2: Collect variable declarations and detect duplicates
        var varDeclarations: [String: UUID] = [:] // varName → row id
        var duplicateErrors: [UUID: CalcError] = [:]

        for entry in parsed {
            guard let ast = entry.ast else { continue }
            if case .assignment(let name, _) = ast {
                if let existingId = varDeclarations[name] {
                    // Mark BOTH rows as duplicate errors
                    let err = CalcError.duplicateVariable(name)
                    duplicateErrors[entry.id] = err
                    duplicateErrors[existingId] = err
                } else {
                    varDeclarations[name] = entry.id
                }
            }
        }

        // Phase 3: Build dependency graph
        // For each row, collect which variables it references
        var rowDeps: [UUID: Set<String>] = [:]
        for entry in parsed {
            guard let ast = entry.ast else { continue }
            let refs = collectVariableReferences(ast)
            rowDeps[entry.id] = refs
        }

        // Phase 4: Topological sort for evaluation order
        // Build graph: row → set of row IDs it depends on (through variables)
        var adjList: [UUID: Set<UUID>] = [:]
        for entry in parsed {
            guard entry.ast != nil else { continue }
            var deps = Set<UUID>()
            for varName in (rowDeps[entry.id] ?? []) {
                if let depRowId = varDeclarations[varName] {
                    if depRowId != entry.id { // self-reference handled differently
                        deps.insert(depRowId)
                    }
                }
            }
            adjList[entry.id] = deps
        }

        // Detect cycles and produce topological order
        let (order, cycleNodes) = topologicalSort(
            nodes: parsed.compactMap { $0.ast != nil ? $0.id : nil },
            adjList: adjList
        )

        // Phase 5: Evaluate in topological order
        var variables: [String: Decimal] = [:]
        var results: [UUID: RowResult] = [:]

        // First, set results for parse errors and duplicates
        for entry in parsed {
            if let err = parseErrors[entry.id] {
                results[entry.id] = RowResult(id: entry.id, result: .failure(err), declaredVariable: nil)
            } else if let err = duplicateErrors[entry.id] {
                let varName = extractDeclaredVarName(entry.ast)
                results[entry.id] = RowResult(id: entry.id, result: .failure(err), declaredVariable: varName)
            } else if cycleNodes.contains(entry.id) {
                let varName = extractDeclaredVarName(entry.ast)
                results[entry.id] = RowResult(id: entry.id, result: .failure(.circularDependency), declaredVariable: varName)
            }
        }

        // Collect incomplete variable declarations
        var incompleteVars: Set<String> = []
        for entry in parsed {
            if parseErrors[entry.id] == .incompleteExpression,
               let name = extractVarNameFromIncompleteRow(entry.expression) {
                incompleteVars.insert(name)
            } else if case .variableRef(let name) = entry.ast, varDeclarations[name] == nil {
                // A row with just a standalone identifier that is not yet declared:
                // user is in the middle of typing a variable declaration!
                incompleteVars.insert(name)
            }
        }

        // Evaluate in topological order
        for rowId in order {
            guard results[rowId] == nil else { continue } // skip if already errored

            guard let entry = parsed.first(where: { $0.id == rowId }),
                  let ast = entry.ast else {
                continue
            }

            let evaluator = Evaluator(variables: variables)
            do {
                let value = try evaluator.evaluate(ast)
                let varName = extractDeclaredVarName(ast)
                results[rowId] = RowResult(id: rowId, result: .success(value), declaredVariable: varName)
                if let varName = varName, duplicateErrors[rowId] == nil {
                    variables[varName] = value
                }
            } catch let error as CalcError {
                var actualError = error
                if case .unknownVariable(let name) = error {
                    if incompleteVars.contains(name) {
                        actualError = .incompleteExpression
                    } else if case .variableRef = ast {
                        actualError = .incompleteExpression
                    }
                }
                let varName = extractDeclaredVarName(ast)
                results[rowId] = RowResult(id: rowId, result: .failure(actualError), declaredVariable: varName)
            } catch {
                results[rowId] = RowResult(id: rowId, result: .failure(.invalidExpression), declaredVariable: nil)
            }
        }

        // Phase 6: Assemble results in original order
        return parsed.map { entry in
            if let r = results[entry.id] {
                return r
            }
            // Empty expression → 0
            return RowResult(id: entry.id, result: .success(0), declaredVariable: nil)
        }
    }

    // MARK: - Helpers

    /// Extract all variable names referenced in the expression (not the declared one).
    private func collectVariableReferences(_ node: ASTNode) -> Set<String> {
        switch node {
        case .number:
            return []
        case .variableRef(let name):
            return [name]
        case .unaryMinus(let operand):
            return collectVariableReferences(operand)
        case .percent(let operand):
            return collectVariableReferences(operand)
        case .binaryOp(_, let left, let right):
            return collectVariableReferences(left).union(collectVariableReferences(right))
        case .assignment(_, let expr):
            return collectVariableReferences(expr)
        }
    }

    /// Extract the declared variable name if this is an assignment node.
    private func extractDeclaredVarName(_ node: ASTNode?) -> String? {
        guard let node = node, case .assignment(let name, _) = node else { return nil }
        return name
    }

    private func extractVarNameFromIncompleteRow(_ expr: String) -> String? {
        let trimmed = expr.trimmingCharacters(in: .whitespaces)
        var lexer = Lexer(trimmed)
        if let tokens = try? lexer.tokenize(),
           tokens.count >= 2,
           case .identifier(let name) = tokens[0],
           tokens[1] == .equals {
            return name
        }
        return nil
    }

    /// Kahn's algorithm for topological sort with cycle detection.
    private func topologicalSort(nodes: [UUID], adjList: [UUID: Set<UUID>]) -> (order: [UUID], cycleNodes: Set<UUID>) {
        let nodeSet = Set(nodes)
        var inDegree: [UUID: Int] = [:]
        var reverseAdj: [UUID: Set<UUID>] = [:]

        for node in nodes {
            if inDegree[node] == nil { inDegree[node] = 0 }
            for dep in (adjList[node] ?? []) {
                guard nodeSet.contains(dep) else { continue }
                inDegree[dep] = (inDegree[dep] ?? 0) // ensure exists
                reverseAdj[dep, default: []].insert(node)
            }
        }

        // Recalculate in-degrees properly
        for node in nodes {
            inDegree[node] = 0
        }
        for node in nodes {
            for dep in (adjList[node] ?? []) {
                guard nodeSet.contains(dep) else { continue }
                // node depends on dep, so dep must come first
                // In-degree: the number of dependencies pointing INTO a node as a prerequisite
                // Actually: adjList[node] = set of nodes that `node` depends on
                // So `node` has an edge FROM dep TO node
                // in-degree of `node` += 1 for each dep
            }
        }

        // Forward graph: forwardAdj[dep] = nodes that depend on dep
        var forwardAdj: [UUID: [UUID]] = [:]
        for node in nodes {
            for dep in (adjList[node] ?? []) {
                guard nodeSet.contains(dep) else { continue }
                forwardAdj[dep, default: []].append(node)
            }
        }

        // In-degree = number of dependencies each node has (that are in our node set)
        for node in nodes {
            inDegree[node] = (adjList[node] ?? []).filter { nodeSet.contains($0) }.count
        }

        var queue: [UUID] = []
        for node in nodes where inDegree[node] == 0 {
            queue.append(node)
        }

        var order: [UUID] = []
        var visited = Set<UUID>()
        var idx = 0

        while idx < queue.count {
            let current = queue[idx]
            idx += 1
            order.append(current)
            visited.insert(current)

            for dependent in (forwardAdj[current] ?? []) {
                inDegree[dependent]! -= 1
                if inDegree[dependent] == 0 {
                    queue.append(dependent)
                }
            }
        }

        let cycleNodes = nodeSet.subtracting(visited)
        return (order, cycleNodes)
    }
}
