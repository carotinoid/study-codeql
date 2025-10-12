/**
 * @name Taint flow with conditional branch information
 * @description Tracks taint flow from input() to os.system() and reports all conditionals
 * @kind path-problem
 * @problem.severity warning
 * @id python/taint-flow-with-conditionals
 */

import python
import semmle.python.ApiGraphs
import semmle.python.dataflow.new.DataFlow
import semmle.python.dataflow.new.TaintTracking

module MyConfig implements DataFlow::ConfigSig {
  predicate isSource(DataFlow::Node source) {
    source = API::builtin("input").getACall().getReturn().asSource()
  }

  predicate isSink(DataFlow::Node sink) {
    sink = API::moduleImport("os").getMember("system").getACall().getParameter(0).asSink()
  }
}

module Flow = TaintTracking::Global<MyConfig>;
import Flow::PathGraph

/**
 * 조건식을 상세하게 표현
 */
string describeCondition(Expr condition) {
  exists(Compare cmp |
    cmp = condition and
    result = cmp.getLeft().toString() + " " + cmp.getOp(0).getSymbol() + " " + cmp.getComparator(0).toString()
  )
  or
  not condition instanceof Compare and
  result = condition.toString()
}

/**
 * PathNode가 If문과 관련있는지 확인하고 관계 설명
 */
predicate nodeRelatedToIf(Flow::PathNode node, If ifStmt, string relation) {
  exists(DataFlow::Node dfNode | dfNode = node.getNode() |
    // 1. 노드가 if 블록 내부에 있음
    exists(Expr e, Stmt s |
      e = dfNode.asExpr() and
      s = e.getParentNode*() and
      ifStmt.getBody().contains(s) and
      relation = "조건: true"
    )
    or
    // 2. 노드가 elif 블록 내부에 있음
    exists(Expr e, Stmt s, If elifStmt |
      e = dfNode.asExpr() and
      s = e.getParentNode*() and
      ifStmt.getOrelse().(StmtList).getItem(0) = elifStmt and
      elifStmt.getBody().contains(s) and
      relation = "조건: true (elif)" and
      ifStmt = elifStmt
    )
    or
    // 3. 노드가 else 블록 내부에 있음
    exists(Expr e, Stmt s, StmtList elseBody |
      e = dfNode.asExpr() and
      s = e.getParentNode*() and
      ifStmt.getOrelse() = elseBody and
      not elseBody.getItem(0) instanceof If and
      elseBody.contains(s) and
      relation = "조건: false (else)"
    )
    or
    // 4. 노드의 표현식이 조건식의 서브표현식인 경우
    exists(Expr nodeExpr |
      nodeExpr = dfNode.asExpr() and
      nodeExpr.getParentNode*() = ifStmt.getTest() and
      relation = "조건식에 사용됨"
    )
  )
}

/**
 * If문의 조건식이 taint 경로상의 노드를 포함하는지 확인 (보조)
 */
predicate ifTestUsesTaintedVariable(Flow::PathNode source, Flow::PathNode sink, If ifStmt) {
  exists(Name varUse, Flow::PathNode pathNode |
    // 조건식 내에서 변수 사용
    varUse = ifStmt.getTest().getASubExpression*() and
    // 그 변수가 taint 경로의 어떤 노드와 같은 변수인지 확인
    Flow::flowPath(source, sink) and
    pathNode = source.getASuccessor*() and
    pathNode.getNode().asExpr().(Name).getId() = varUse.getId() and
    // 중요: 같은 함수 내에 있어야 함
    ifStmt.getScope() = pathNode.getNode().asExpr().getScope()
  )
}

/**
 * 경로상의 모든 관련 조건문 수집
 */
string describeAllConditionals(Flow::PathNode source, Flow::PathNode sink) {
  result = concat(If ifStmt, int line, string funcName, string relations |
    line = ifStmt.getLocation().getStartLine() and
    funcName = ifStmt.getScope().getName() and
    // 모든 관계를 하나의 문자열로 합침
    relations = concat(string rel |
      (
        exists(Flow::PathNode node |
          Flow::flowPath(source, sink) and
          node = source.getASuccessor*() and
          nodeRelatedToIf(node, ifStmt, rel)
        )
        or
        (
          ifTestUsesTaintedVariable(source, sink, ifStmt) and
          rel = "조건식에 사용됨"
        )
      )
      | "[" + rel + "]", " "
    )
    |
    "\n  Line " + line.toString() + " [" + funcName + "()] " + relations + " " + 
    describeCondition(ifStmt.getTest()),
    "" order by line
  )
}

from Flow::PathNode source, Flow::PathNode sink
where Flow::flowPath(source, sink)
select sink.getNode(), source, sink,
  "Taint flow from input() to os.system()" + describeAllConditionals(source, sink)